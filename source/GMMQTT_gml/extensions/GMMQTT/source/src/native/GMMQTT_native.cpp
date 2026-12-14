// GMMQTT extension: the GML API (declarations generated in code_gen/native/GMMQTTInternal_native.h).
// mqtt_codec.* encodes and decodes MQTT packets, mqtt_transport.* moves the bytes (TCP, TLS, WebSocket); this file holds
// the clients: one network thread each, the MQTT session (QoS 1/2 hand-shakes, keep-alive, reconnects, offline queue)
// and the callbacks to GML.
#include "GMMQTT_native.h"

#include "mqtt_codec.h"
#include "mqtt_transport.h"

#include <mbedtls/build_info.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <deque>
#include <fstream>
#include <map>
#include <memory>
#include <mutex>
#include <set>
#include <sstream>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

using namespace gm::wire;
using namespace gm_structs;
using namespace gm_enums;

#define GMMQTT_VERSION "1.0.0"

namespace
{

using Clock = std::chrono::steady_clock;
using Ms = std::chrono::milliseconds;

constexpr int RES_OK = 0, RES_INVALID_CLIENT = -1, RES_INVALID_ARGUMENT = -2, RES_NOT_CONNECTED = -3, RES_QUEUE_FULL = -4,
              RES_UNSUPPORTED = -5, RES_TOO_LARGE = -6, RES_FAILED = -7, RES_CANCELLED = -8;
constexpr int S_DISCONNECTED = 0, S_CONNECTING = 1, S_CONNECTED = 2, S_WAITING = 3, S_DISCONNECTING = 4;
constexpr auto PAYLOAD_KEEP = std::chrono::seconds(60);
constexpr std::size_t PAYLOAD_MAX_BYTES = 64u << 20;        // unread payloads kept at most (oldest dropped first)
constexpr auto DISCONNECT_GRACE = std::chrono::seconds(5);  // mqtt_disconnect waits this long for acknowledgements

// ------------------------------------------------------------
// Last error of the synchronous calls
// ------------------------------------------------------------
std::mutex g_err_mtx;
std::string g_last_error;

int fail(int code, const std::string& msg)
{
    std::lock_guard<std::mutex> lock(g_err_mtx);
    g_last_error = msg;
    return code;
}
int succeed(int value = RES_OK)
{
    std::lock_guard<std::mutex> lock(g_err_mtx);
    g_last_error.clear();
    return value;
}

std::atomic<bool> g_shutdown{ false };
std::atomic<std::int32_t> g_next_request{ 0 };

std::int32_t next_request()
{
    std::int32_t id = ++g_next_request;
    if (id >= 0x7FFFFFF0)
    {
        g_next_request = 1;
        id = 1;
    }
    return id;
}

// ------------------------------------------------------------
// Payloads a callback can't carry, kept until mqtt_payload_read / mqtt_payload_free (or 60 s)
// ------------------------------------------------------------
struct Payload
{
    std::vector<std::uint8_t> bytes;
    Clock::time_point created;
};
std::mutex g_payload_mtx;
std::map<std::int32_t, Payload> g_payloads;  // ordered by id = by age
std::size_t g_payload_bytes = 0;
std::int32_t g_payload_next = 0;

std::int32_t payload_store(std::vector<std::uint8_t>&& bytes)
{
    const auto now = Clock::now();
    std::lock_guard<std::mutex> lock(g_payload_mtx);
    while (!g_payloads.empty() &&
           (now - g_payloads.begin()->second.created > PAYLOAD_KEEP || g_payload_bytes + bytes.size() > PAYLOAD_MAX_BYTES))
    {
        g_payload_bytes -= g_payloads.begin()->second.bytes.size();
        g_payloads.erase(g_payloads.begin());
    }
    if (g_payload_next >= 0x7FFFFFF0) g_payload_next = 0;
    const std::int32_t id = ++g_payload_next;
    g_payload_bytes += bytes.size();
    g_payloads[id] = Payload{ std::move(bytes), now };
    return id;
}

// ------------------------------------------------------------
// Client configuration (MqttOptions, checked)
// ------------------------------------------------------------
struct Config
{
    mqtt::Url url;
    std::string url_text;
    int version = 5;
    std::string client_id;
    bool clean_start = true;
    int keep_alive = 60;
    std::uint32_t session_expiry = 0;
    std::optional<std::string> username, password;
    int connect_timeout_ms = 10000;
    bool auto_reconnect = true;
    int reconnect_min_ms = 1000, reconnect_max_ms = 30000;
    bool resubscribe = true;
    int max_queued = 1000;
    std::optional<std::string> will_topic;
    std::string will_payload;
    int will_qos = 0;
    bool will_retain = false;
    std::optional<std::uint32_t> will_delay, will_expiry;
    std::vector<std::pair<std::string, std::string>> user_properties;
    std::uint16_t receive_maximum = 65535;
    std::uint32_t maximum_packet_size = 0;
    std::uint16_t topic_alias_maximum = 16;
    mqtt::TlsOptions tls;
};

bool to_u32(double v, std::uint32_t& out)
{
    if (!std::isfinite(v) || v < 0 || v > 4294967295.0) return false;
    out = (std::uint32_t)v;
    return true;
}

bool pairs_from(const std::vector<std::string>& flat, std::vector<std::pair<std::string, std::string>>& out, std::string& err)
{
    if (flat.size() % 2 != 0) { err = "user_properties must be [name, value, name, value, ...]"; return false; }
    for (std::size_t i = 0; i < flat.size(); i += 2)
    {
        if (flat[i].size() > 65535 || flat[i + 1].size() > 65535) { err = "a user property is longer than 65535 bytes"; return false; }
        out.emplace_back(flat[i], flat[i + 1]);
    }
    return true;
}

std::string read_file(const std::string& path, bool& ok)
{
    std::ifstream f(path, std::ios::binary);
#if (defined(__linux__) && !defined(__ANDROID__)) || defined(__APPLE__)
    // GameMaker ships included files with lower-case names on Linux and iOS: "My_CA.crt" is my_ca.crt there
    if (!f)
    {
        std::string lower = path;
        size_t slash = lower.find_last_of('/');
        for (size_t i = slash == std::string::npos ? 0 : slash + 1; i < lower.size(); ++i)
            if (lower[i] >= 'A' && lower[i] <= 'Z') lower[i] = char(lower[i] - 'A' + 'a');
        f.clear();
        f.open(lower, std::ios::binary);
    }
#endif
    ok = (bool)f;
    std::stringstream ss;
    ss << f.rdbuf();
    return ss.str();
}

std::string random_client_id()
{
    std::uint8_t b[4];
    mqtt::random_bytes(b, sizeof(b));
    char s[32];
    std::snprintf(s, sizeof(s), "gmmqtt-%02x%02x%02x%02x", b[0], b[1], b[2], b[3]);
    return s;
}

bool make_config(std::string_view url, const std::optional<MqttOptions>& in, Config& c, std::string& err)
{
    c.url_text = std::string(url);
    if (!mqtt::parse_url(c.url_text, c.url, err)) return false;
    if (!in) return true;
    const MqttOptions& o = *in;
    if (o.version)
    {
        int v = (int)*o.version;
        if (v != 4 && v != 5) { err = "version must be MqttVersion.V311 (4) or MqttVersion.V5 (5)"; return false; }
        c.version = v;
    }
    if (o.client_id) c.client_id = *o.client_id;
    if (c.client_id.size() > 65535) { err = "client_id is too long"; return false; }
    if (o.clean_start) c.clean_start = *o.clean_start;
    if (o.keep_alive)
    {
        if (*o.keep_alive < 0 || *o.keep_alive > 65535) { err = "keep_alive must be 0..65535 seconds"; return false; }
        c.keep_alive = *o.keep_alive;
    }
    if (o.session_expiry && !to_u32(*o.session_expiry, c.session_expiry)) { err = "session_expiry must be 0..4294967295"; return false; }
    c.username = o.username;
    c.password = o.password;
    if (c.version == 4 && c.password && !c.username) { err = "MQTT 3.1.1 needs a username with a password"; return false; }
    if (o.connect_timeout_ms && *o.connect_timeout_ms > 0) c.connect_timeout_ms = *o.connect_timeout_ms;
    if (o.auto_reconnect) c.auto_reconnect = *o.auto_reconnect;
    if (o.reconnect_min_ms && *o.reconnect_min_ms > 0) c.reconnect_min_ms = *o.reconnect_min_ms;
    if (o.reconnect_max_ms && *o.reconnect_max_ms > 0) c.reconnect_max_ms = *o.reconnect_max_ms;
    if (c.reconnect_max_ms < c.reconnect_min_ms) c.reconnect_max_ms = c.reconnect_min_ms;
    if (o.resubscribe) c.resubscribe = *o.resubscribe;
    if (o.max_queued)
    {
        if (*o.max_queued < 0) { err = "max_queued must be >= 0"; return false; }
        c.max_queued = *o.max_queued;
    }
    if (o.will_topic)
    {
        if (!mqtt::valid_topic_name(*o.will_topic, err)) { err = "will_topic: " + err; return false; }
        c.will_topic = o.will_topic;
        if (o.will_payload) c.will_payload = *o.will_payload;
        if (o.will_qos)
        {
            if (*o.will_qos < 0 || *o.will_qos > 2) { err = "will_qos must be 0, 1 or 2"; return false; }
            c.will_qos = *o.will_qos;
        }
        if (o.will_retain) c.will_retain = *o.will_retain;
        std::uint32_t v;
        if (o.will_delay) { if (!to_u32(*o.will_delay, v)) { err = "will_delay must be >= 0"; return false; } c.will_delay = v; }
        if (o.will_message_expiry) { if (!to_u32(*o.will_message_expiry, v)) { err = "will_message_expiry must be >= 0"; return false; } c.will_expiry = v; }
    }
    if (o.user_properties && !pairs_from(*o.user_properties, c.user_properties, err)) return false;
    if (o.receive_maximum)
    {
        if (*o.receive_maximum < 1 || *o.receive_maximum > 65535) { err = "receive_maximum must be 1..65535"; return false; }
        c.receive_maximum = (std::uint16_t)*o.receive_maximum;
    }
    if (o.maximum_packet_size && !to_u32(*o.maximum_packet_size, c.maximum_packet_size)) { err = "maximum_packet_size must be >= 0"; return false; }
    if (o.topic_alias_maximum)
    {
        if (*o.topic_alias_maximum < 0 || *o.topic_alias_maximum > 65535) { err = "topic_alias_maximum must be 0..65535"; return false; }
        c.topic_alias_maximum = (std::uint16_t)*o.topic_alias_maximum;
    }
    if (o.tls_verify) c.tls.verify = *o.tls_verify;
    if (o.tls_ca_pem) c.tls.ca_pem = *o.tls_ca_pem;
    if (o.tls_ca_file && !o.tls_ca_file->empty())
    {
        bool ok;
        std::string pem = read_file(*o.tls_ca_file, ok);
        if (!ok) { err = "tls_ca_file: can't read '" + *o.tls_ca_file + "'"; return false; }
        c.tls.ca_pem += (c.tls.ca_pem.empty() ? "" : "\n") + pem;
    }
    if (o.tls_cert_pem) c.tls.cert_pem = *o.tls_cert_pem;
    if (o.tls_key_pem) c.tls.key_pem = *o.tls_key_pem;
    if (o.tls_key_password) c.tls.key_password = *o.tls_key_password;
    if (o.tls_server_name) c.tls.server_name = *o.tls_server_name;
    return true;
}

// ------------------------------------------------------------
// Requests from GML to the network thread
// ------------------------------------------------------------
struct PubItem
{
    std::int32_t request = 0;
    std::string topic;
    std::vector<std::uint8_t> payload;
    int qos = 0;
    bool retain = false;
    mqtt::Properties props;  // sent with MQTT 5 only
    std::optional<GMFunction> cb;
    std::uint16_t packet_id = 0;
    int stage = 0;  // 0 queued, 1 sent (waiting for PUBACK / PUBREC), 2 PUBREL sent (waiting for PUBCOMP)
};

struct SubItem
{
    std::int32_t request = 0;  // 0 = internal (resubscribe)
    bool unsubscribe = false;
    std::vector<std::string> filters;
    std::uint8_t options = 0;  // SUBSCRIBE options byte
    std::uint32_t sub_id = 0;
    std::optional<GMFunction> cb;
    std::uint16_t packet_id = 0;
};

struct Cmd
{
    enum Kind { Connect, Disconnect, Publish, Subscribe } kind = Connect;
    int reason = 0;
    PubItem pub;
    SubItem sub;
};

struct Client
{
    std::int32_t id = 0;
    Config cfg;
    GMFunction on_status, on_message;

    std::mutex mtx;  // guards cmds and destroy
    std::deque<Cmd> cmds;
    bool destroy = false;

    std::atomic<int> state{ S_DISCONNECTED };
    std::atomic<int> queued{ 0 };   // publishes accepted and not written yet
    std::atomic<int> pending{ 0 };  // publishes accepted and not finished
    std::atomic<bool> exited{ false };

    std::mutex cb_mtx;  // guards `silent` so no status / message callback slips out after mqtt_destroy
    bool silent = false;

    mqtt::Waker waker;
    std::thread thread;
};

std::mutex g_clients_mtx;
std::unordered_map<std::int32_t, std::shared_ptr<Client>> g_clients;
std::vector<std::shared_ptr<Client>> g_dying;  // destroyed, thread still finishing
std::int32_t g_next_client = 0;

std::shared_ptr<Client> find_client(std::int32_t id)
{
    std::lock_guard<std::mutex> lock(g_clients_mtx);
    auto it = g_clients.find(id);
    return it == g_clients.end() ? nullptr : it->second;
}

// Joins the threads of destroyed clients that have finished (with g_clients_mtx held)
void reap_dying_locked()
{
    for (auto it = g_dying.begin(); it != g_dying.end();)
    {
        if ((*it)->exited)
        {
            if ((*it)->thread.joinable()) (*it)->thread.join();
            it = g_dying.erase(it);
        }
        else ++it;
    }
}

void call_publish_cb(const PubItem& p, std::int32_t client, bool ok, int result, int reason, const std::string& error)
{
    if (!p.cb || !*p.cb || g_shutdown) return;
    MqttPublishResult r{ client, p.request, ok, result, reason, error };
    p.cb->call(r);
}

void call_sub_cb(const SubItem& s, std::int32_t client, bool ok, int result, std::vector<double> codes, const std::string& error)
{
    if (!s.cb || !*s.cb || g_shutdown) return;
    MqttSubscribeResult r{ client, s.request, ok, result, std::move(codes), error };
    s.cb->call(r);
}

bool is_fatal_connack(int version, int code)
{
    if (version == 4) return code == 1 || code == 2 || code == 4 || code == 5;
    return code == 0x81 || code == 0x82 || code == 0x84 || code == 0x85 || code == 0x86 || code == 0x87 || code == 0x8A || code == 0x8C;
}

std::string reason_text(int code) { return std::string(mqtt::reason_name(code)) + " (" + std::to_string(code) + ")"; }

// ============================================================
// The network thread of one client
// ============================================================
class Session
{
public:
    explicit Session(Client& c) : c_(c) {}
    void run();

private:
    Client& c_;
    const Config& cfg() const { return c_.cfg; }
    int state_ = S_DISCONNECTED;
    mqtt::Transport tr_;
    std::vector<std::uint8_t> in_;
    bool awaiting_connack_ = false;
    bool broken_ = false;  // a write failed: handled after the current step
    Clock::time_point connect_deadline_, reconnect_at_, last_send_, ping_sent_, disconnect_deadline_;
    bool ping_out_ = false;
    int attempt_ = 0;
    int reconnect_ms_ = 0;
    bool want_connect_ = false;
    int disconnect_reason_ = 0;
    std::string assigned_id_;
    std::string effective_id_;

    // What the broker allows (CONNACK)
    int keep_alive_ = 60;
    std::uint16_t server_receive_max_ = 65535;
    int server_max_qos_ = 2;
    bool server_retain_ = true;
    std::uint32_t server_max_packet_ = 0;
    int server_keep_alive_ = -1;
    bool session_present_ = false;
    std::string reason_string_;

    std::deque<PubItem> queue_;                   // waiting to be sent
    std::map<std::uint16_t, PubItem> inflight_;   // QoS 1/2 sent, waiting for the hand-shake
    std::deque<SubItem> sub_queue_;               // SUBSCRIBE / UNSUBSCRIBE waiting to be sent
    std::map<std::uint16_t, SubItem> sub_wait_;   // sent, waiting for SUBACK / UNSUBACK
    std::set<std::uint16_t> qos2_received_;       // QoS 2 messages received, PUBREL not yet
    std::unordered_map<std::uint16_t, std::string> aliases_;  // topic aliases from the broker
    std::map<std::string, std::pair<std::uint8_t, std::uint32_t>> subscriptions_;  // for resubscribe
    std::uint16_t next_packet_id_ = 0;

    bool v5() const { return cfg().version == 5; }

    void set_state(int s, const std::string& error = "", int reason = -1);
    void take_commands(bool& destroy);
    void start_attempt();
    void connection_failed(const std::string& error, int reason, bool fatal);
    void cancel_everything(const std::string& why);
    void send_packet(std::uint8_t header, const mqtt::Writer& body);
    void send_connect();
    void pump();
    bool send_publish(PubItem& p, bool dup);
    void send_sub(SubItem& s);
    std::uint16_t alloc_packet_id();
    void handle_packet(std::uint8_t header, const std::uint8_t* body, std::size_t size);
    void on_connack(mqtt::Reader& r);
    void on_publish(std::uint8_t header, mqtt::Reader& r);
    void on_ack(int type, mqtt::Reader& r);
    void on_suback(bool unsub, mqtt::Reader& r);
    void on_disconnect(mqtt::Reader& r);
    void finish_publish(std::uint16_t id, bool ok, int result, int reason, const std::string& error);
    void protocol_error(const std::string& what) { connection_failed("protocol error: " + what, -1, false); }
    void read_and_process();
    int next_timeout_ms() const;
};

void Session::set_state(int s, const std::string& error, int reason)
{
    state_ = s;
    c_.state = s;
    MqttStatus st{};
    st.client = c_.id;
    st.state = s;
    st.session_present = s == S_CONNECTED && session_present_;
    st.reason_code = reason;
    st.error = error;
    st.reconnect_ms = s == S_WAITING ? reconnect_ms_ : 0;
    st.attempt = attempt_;
    st.version = cfg().version;
    st.assigned_client_id = s == S_CONNECTED ? assigned_id_ : "";
    st.server_keep_alive = server_keep_alive_;
    st.maximum_qos = server_max_qos_;
    st.retain_available = server_retain_;
    st.maximum_packet_size = (double)server_max_packet_;
    st.receive_maximum = server_receive_max_;
    st.reason_string = reason_string_;
    std::lock_guard<std::mutex> lock(c_.cb_mtx);
    if (!c_.silent && !g_shutdown) c_.on_status.call(st);
}

void Session::take_commands(bool& destroy)
{
    std::deque<Cmd> cmds;
    {
        std::lock_guard<std::mutex> lock(c_.mtx);
        cmds.swap(c_.cmds);
        destroy = c_.destroy;
    }
    c_.waker.drain();
    for (auto& cmd : cmds)
    {
        switch (cmd.kind)
        {
        case Cmd::Publish: queue_.push_back(std::move(cmd.pub)); break;
        case Cmd::Subscribe: sub_queue_.push_back(std::move(cmd.sub)); break;
        case Cmd::Connect: want_connect_ = true; break;
        case Cmd::Disconnect:
            want_connect_ = false;
            disconnect_reason_ = cmd.reason;
            if (state_ == S_CONNECTED)
            {
                disconnect_deadline_ = Clock::now() + DISCONNECT_GRACE;
                set_state(S_DISCONNECTING);
            }
            else if (state_ != S_DISCONNECTING)
            {
                bool was_active = state_ != S_DISCONNECTED;
                tr_.close();
                awaiting_connack_ = false;
                cancel_everything("mqtt_disconnect was called before it was sent");
                if (was_active) set_state(S_DISCONNECTED);
            }
            break;
        }
    }
}

void Session::cancel_everything(const std::string& why)
{
    for (auto& p : queue_)
    {
        if (p.stage == 0) --c_.queued;
        --c_.pending;
        call_publish_cb(p, c_.id, false, RES_CANCELLED, -1, why);
    }
    queue_.clear();
    for (auto& kv : inflight_)
    {
        --c_.pending;
        call_publish_cb(kv.second, c_.id, false, RES_CANCELLED, -1, why);
    }
    inflight_.clear();
    for (auto& s : sub_queue_) call_sub_cb(s, c_.id, false, RES_CANCELLED, {}, why);
    sub_queue_.clear();
    for (auto& kv : sub_wait_) call_sub_cb(kv.second, c_.id, false, RES_CANCELLED, {}, why);
    sub_wait_.clear();
}

void Session::start_attempt()
{
    want_connect_ = false;
    ++attempt_;
    in_.clear();
    awaiting_connack_ = false;
    broken_ = false;
    ping_out_ = false;
    reason_string_.clear();
    connect_deadline_ = Clock::now() + Ms(cfg().connect_timeout_ms);
    set_state(S_CONNECTING);
    if (tr_.start(cfg().url, cfg().tls) == mqtt::Transport::Failed) connection_failed(tr_.error(), -1, false);
}

void Session::connection_failed(const std::string& error, int reason, bool fatal)
{
    tr_.close();
    awaiting_connack_ = false;
    ping_out_ = false;
    in_.clear();
    aliases_.clear();
    // Sent but unanswered: SUBSCRIBE / UNSUBSCRIBE go again after the reconnect
    for (auto it = sub_wait_.rbegin(); it != sub_wait_.rend(); ++it)
    {
        it->second.packet_id = 0;
        sub_queue_.push_front(std::move(it->second));
    }
    sub_wait_.clear();
    if (state_ == S_DISCONNECTING)
    {
        cancel_everything("the connection closed during mqtt_disconnect");
        set_state(S_DISCONNECTED, error, reason);
        return;
    }
    if (cfg().auto_reconnect && !fatal)
    {
        int shift = std::min(attempt_ > 0 ? attempt_ - 1 : 0, 16);
        long long ms = (long long)cfg().reconnect_min_ms << shift;
        if (ms > cfg().reconnect_max_ms) ms = cfg().reconnect_max_ms;
        reconnect_ms_ = (int)ms;
        reconnect_at_ = Clock::now() + Ms(reconnect_ms_);
        set_state(S_WAITING, error, reason);
    }
    else
    {
        set_state(S_DISCONNECTED, error, reason);
    }
}

std::uint16_t Session::alloc_packet_id()
{
    for (int i = 0; i < 65536; ++i)
    {
        if (++next_packet_id_ == 0) next_packet_id_ = 1;
        std::uint16_t id = next_packet_id_;
        if (!inflight_.count(id) && !sub_wait_.count(id)) return id;
    }
    return 0;
}

void Session::send_packet(std::uint8_t header, const mqtt::Writer& body)
{
    if (broken_) return;
    if (!tr_.send(mqtt::frame(header, body.bytes))) { broken_ = true; return; }
    last_send_ = Clock::now();
}

void Session::send_connect()
{
    const Config& c = cfg();
    if (effective_id_.empty()) effective_id_ = c.client_id;
    if (effective_id_.empty() && c.version == 4) effective_id_ = random_client_id();
    mqtt::Writer w;
    w.str("MQTT");
    w.u8((std::uint8_t)c.version);
    std::uint8_t flags = 0;
    if (c.clean_start) flags |= 0x02;
    if (c.will_topic) flags |= (std::uint8_t)(0x04 | (c.will_qos << 3) | (c.will_retain ? 0x20 : 0));
    if (c.password) flags |= 0x40;
    if (c.username) flags |= 0x80;
    w.u8(flags);
    w.u16((std::uint16_t)c.keep_alive);
    if (v5())
    {
        mqtt::Properties p;
        if (c.session_expiry) p.session_expiry = c.session_expiry;
        if (c.receive_maximum != 65535) p.receive_maximum = c.receive_maximum;
        if (c.maximum_packet_size) p.maximum_packet_size = c.maximum_packet_size;
        if (c.topic_alias_maximum) p.topic_alias_maximum = c.topic_alias_maximum;
        p.user = c.user_properties;
        w.properties(p);
    }
    w.str(effective_id_);
    if (c.will_topic)
    {
        if (v5())
        {
            mqtt::Properties wp;
            wp.will_delay = c.will_delay;
            wp.message_expiry = c.will_expiry;
            w.properties(wp);
        }
        w.str(*c.will_topic);
        w.str(c.will_payload);
    }
    if (c.username) w.str(*c.username);
    if (c.password) w.str(*c.password);
    keep_alive_ = c.keep_alive;
    send_packet(mqtt::CONNECT << 4, w);
    awaiting_connack_ = true;
}

bool Session::send_publish(PubItem& p, bool dup)
{
    mqtt::Writer w;
    w.str(p.topic);
    if (p.qos > 0) w.u16(p.packet_id);
    if (v5()) w.properties(p.props);
    w.raw(p.payload.data(), p.payload.size());
    std::uint8_t header = (std::uint8_t)((mqtt::PUBLISH << 4) | (dup ? 0x08 : 0) | (p.qos << 1) | (p.retain ? 1 : 0));
    send_packet(header, w);
    return !broken_;
}

void Session::send_sub(SubItem& s)
{
    s.packet_id = alloc_packet_id();
    mqtt::Writer w;
    w.u16(s.packet_id);
    if (v5())
    {
        mqtt::Properties p;
        if (!s.unsubscribe && s.sub_id) p.subscription_ids.push_back(s.sub_id);
        w.properties(p);
    }
    for (const auto& f : s.filters)
    {
        w.str(f);
        if (!s.unsubscribe) w.u8(v5() ? s.options : (std::uint8_t)(s.options & 0x03));
    }
    send_packet(s.unsubscribe ? (std::uint8_t)((mqtt::UNSUBSCRIBE << 4) | 0x02) : (std::uint8_t)((mqtt::SUBSCRIBE << 4) | 0x02), w);
}

// Sends what waits, within the broker's limits
void Session::pump()
{
    if (state_ != S_CONNECTED && state_ != S_DISCONNECTING) return;
    while (!sub_queue_.empty() && !broken_)
    {
        SubItem s = std::move(sub_queue_.front());
        sub_queue_.pop_front();
        send_sub(s);
        std::uint16_t id = s.packet_id;
        sub_wait_[id] = std::move(s);
    }
    while (!queue_.empty() && !broken_)
    {
        if (tr_.wants_write()) break;  // the socket is full: wait for it
        PubItem& p = queue_.front();
        std::string why;
        int result = RES_OK;
        if (p.qos > server_max_qos_) { result = RES_UNSUPPORTED; why = "the broker allows QoS " + std::to_string(server_max_qos_) + " at most"; }
        else if (p.retain && !server_retain_) { result = RES_UNSUPPORTED; why = "the broker does not support retained messages"; }
        if (result == RES_OK && server_max_packet_)
        {
            std::size_t est = p.topic.size() + p.payload.size() + 16;
            for (auto& kv : p.props.user) est += kv.first.size() + kv.second.size() + 5;
            if (p.props.content_type) est += p.props.content_type->size() + 3;
            if (p.props.response_topic) est += p.props.response_topic->size() + 3;
            if (p.props.correlation_data) est += p.props.correlation_data->size() + 3;
            if (est > server_max_packet_) { result = RES_TOO_LARGE; why = "larger than the broker's maximum packet size (" + std::to_string(server_max_packet_) + " bytes)"; }
        }
        if (result != RES_OK)
        {
            PubItem dead = std::move(p);
            queue_.pop_front();
            --c_.queued;
            --c_.pending;
            call_publish_cb(dead, c_.id, false, result, -1, why);
            continue;
        }
        if (p.qos > 0)
        {
            if (inflight_.size() >= server_receive_max_) break;
            p.packet_id = alloc_packet_id();
            if (!p.packet_id) break;
        }
        PubItem item = std::move(p);
        queue_.pop_front();
        --c_.queued;
        if (!send_publish(item, false))
        {
            // the connection broke: keep it for the next connection
            ++c_.queued;
            item.packet_id = 0;
            queue_.push_front(std::move(item));
            break;
        }
        if (item.qos == 0)
        {
            --c_.pending;
            call_publish_cb(item, c_.id, true, RES_OK, -1, "");
        }
        else
        {
            item.stage = 1;
            std::uint16_t id = item.packet_id;
            inflight_[id] = std::move(item);
        }
    }
}

void Session::finish_publish(std::uint16_t id, bool ok, int result, int reason, const std::string& error)
{
    auto it = inflight_.find(id);
    if (it == inflight_.end()) return;
    PubItem p = std::move(it->second);
    inflight_.erase(it);
    --c_.pending;
    call_publish_cb(p, c_.id, ok, result, reason, error);
}

void Session::on_connack(mqtt::Reader& r)
{
    std::uint8_t flags = r.u8();
    int code = r.u8();
    mqtt::Properties p;
    if (v5() && r.left() > 0) r.properties(p);
    if (!r.ok) { protocol_error("bad CONNACK"); return; }
    awaiting_connack_ = false;
    reason_string_ = p.reason_string ? *p.reason_string : "";
    if (code != 0)
    {
        std::string why = v5() ? reason_text(code) : std::string(mqtt::connack_v311_name(code)) + " (" + std::to_string(code) + ")";
        if (!reason_string_.empty()) why += ": " + reason_string_;
        connection_failed("the broker refused the connection: " + why, code, is_fatal_connack(cfg().version, code));
        return;
    }
    session_present_ = (flags & 1) != 0;
    server_receive_max_ = p.receive_maximum ? *p.receive_maximum : 65535;
    if (server_receive_max_ == 0) server_receive_max_ = 1;
    server_max_qos_ = p.maximum_qos ? *p.maximum_qos : 2;
    server_retain_ = p.retain_available ? *p.retain_available != 0 : true;
    server_max_packet_ = p.maximum_packet_size ? *p.maximum_packet_size : 0;
    server_keep_alive_ = p.server_keep_alive ? (int)*p.server_keep_alive : -1;
    keep_alive_ = server_keep_alive_ >= 0 ? server_keep_alive_ : cfg().keep_alive;
    if (p.assigned_client_id)
    {
        assigned_id_ = *p.assigned_client_id;
        effective_id_ = assigned_id_;  // keep the same identity (and session) when reconnecting
    }
    attempt_ = 0;

    if (!session_present_)
    {
        qos2_received_.clear();
        // The broker forgot the session: unacknowledged publishes are sent again as new messages
        for (auto it = inflight_.rbegin(); it != inflight_.rend(); ++it)
        {
            it->second.stage = 0;
            it->second.packet_id = 0;
            ++c_.queued;
            queue_.push_front(std::move(it->second));
        }
        inflight_.clear();
        if (cfg().resubscribe)
        {
            for (const auto& kv : subscriptions_)
            {
                SubItem s;
                s.filters.push_back(kv.first);
                s.options = kv.second.first;
                s.sub_id = kv.second.second;
                sub_queue_.push_front(std::move(s));
            }
        }
    }
    set_state(S_CONNECTED, "", code);
    if (session_present_)
    {
        // Resume the hand-shakes the broker remembers
        for (auto& kv : inflight_)
        {
            if (kv.second.stage == 1) send_publish(kv.second, true);
            else
            {
                mqtt::Writer w;
                w.u16(kv.first);
                send_packet((std::uint8_t)((mqtt::PUBREL << 4) | 0x02), w);
            }
        }
    }
    pump();
}

void Session::on_publish(std::uint8_t header, mqtt::Reader& r)
{
    int qos = (header >> 1) & 3;
    bool dup = (header & 0x08) != 0, retain = (header & 1) != 0;
    if (qos == 3) { protocol_error("PUBLISH with QoS 3"); return; }
    std::string topic = r.str();
    std::uint16_t id = qos > 0 ? r.u16() : 0;
    mqtt::Properties p;
    if (v5()) r.properties(p);
    if (!r.ok) { protocol_error("bad PUBLISH"); return; }
    if (p.topic_alias)
    {
        std::uint16_t a = *p.topic_alias;
        if (a == 0 || a > cfg().topic_alias_maximum) { protocol_error("topic alias out of range"); return; }
        if (topic.empty())
        {
            auto it = aliases_.find(a);
            if (it == aliases_.end()) { protocol_error("unknown topic alias"); return; }
            topic = it->second;
        }
        else aliases_[a] = topic;
    }
    if (topic.empty()) { protocol_error("PUBLISH without a topic"); return; }
    const std::uint8_t* data = r.here();
    std::size_t n = r.left();

    if (qos == 2 && qos2_received_.count(id))
    {
        // Already delivered: only answer again
        mqtt::Writer w;
        w.u16(id);
        send_packet(mqtt::PUBREC << 4, w);
        return;
    }

    MqttMessage m{};
    m.client = c_.id;
    m.topic = topic;
    m.size = (std::int32_t)n;
    m.qos = qos;
    m.retain = retain;
    m.dup = dup;
    m.payload_format = p.payload_format ? (int)*p.payload_format : -1;
    m.message_expiry = p.message_expiry ? (double)*p.message_expiry : -1.0;
    if (p.content_type) m.content_type = *p.content_type;
    if (p.response_topic) m.response_topic = *p.response_topic;
    if (p.correlation_data) m.correlation_data = *p.correlation_data;
    for (auto sid : p.subscription_ids) m.subscription_ids.push_back((double)sid);
    for (auto& kv : p.user) { m.user_properties.push_back(kv.first); m.user_properties.push_back(kv.second); }
    if (mqtt::valid_utf8(data, n, false)) m.text.assign((const char*)data, n);
    else m.payload = payload_store(std::vector<std::uint8_t>(data, data + n));
    {
        std::lock_guard<std::mutex> lock(c_.cb_mtx);
        if (!c_.silent && !g_shutdown) c_.on_message.call(m);
    }

    if (qos == 1)
    {
        mqtt::Writer w;
        w.u16(id);
        send_packet(mqtt::PUBACK << 4, w);
    }
    else if (qos == 2)
    {
        qos2_received_.insert(id);
        mqtt::Writer w;
        w.u16(id);
        send_packet(mqtt::PUBREC << 4, w);
    }
}

void Session::on_ack(int type, mqtt::Reader& r)
{
    std::uint16_t id = r.u16();
    int reason = 0;
    mqtt::Properties p;
    if (v5() && r.left() >= 1) reason = r.u8();
    if (v5() && r.left() >= 1) r.properties(p);
    if (!r.ok) { protocol_error("bad acknowledgement"); return; }
    std::string why = reason >= 0x80 ? reason_text(reason) + (p.reason_string ? ": " + *p.reason_string : std::string()) : "";
    int reported = v5() ? reason : -1;
    if (type == mqtt::PUBREL)
    {
        qos2_received_.erase(id);
        mqtt::Writer w;
        w.u16(id);
        send_packet(mqtt::PUBCOMP << 4, w);
        return;
    }
    auto it = inflight_.find(id);
    if (it == inflight_.end()) return;  // late or unknown: ignore
    if (type == mqtt::PUBACK)
    {
        if (it->second.qos != 1) return;
        finish_publish(id, reason < 0x80, reason < 0x80 ? RES_OK : RES_FAILED, reported, why);
    }
    else if (type == mqtt::PUBREC)
    {
        if (it->second.qos != 2) return;
        if (reason >= 0x80) { finish_publish(id, false, RES_FAILED, reported, why); return; }
        it->second.stage = 2;
        mqtt::Writer w;
        w.u16(id);
        send_packet((std::uint8_t)((mqtt::PUBREL << 4) | 0x02), w);
    }
    else if (type == mqtt::PUBCOMP)
    {
        if (it->second.qos != 2) return;
        finish_publish(id, reason < 0x80, reason < 0x80 ? RES_OK : RES_FAILED, reported, why);
    }
    pump();  // the receive window may have room again
}

void Session::on_suback(bool unsub, mqtt::Reader& r)
{
    std::uint16_t id = r.u16();
    mqtt::Properties p;
    if (v5()) r.properties(p);
    if (!r.ok) { protocol_error(unsub ? "bad UNSUBACK" : "bad SUBACK"); return; }
    auto it = sub_wait_.find(id);
    if (it == sub_wait_.end()) return;
    SubItem s = std::move(it->second);
    sub_wait_.erase(it);
    std::vector<double> codes;
    while (r.left() > 0) codes.push_back((double)r.u8());
    if (unsub && !v5()) codes.assign(s.filters.size(), 0.0);
    if (codes.size() != s.filters.size()) { protocol_error("the acknowledgement has the wrong number of reason codes"); return; }
    bool ok = true;
    std::string why;
    for (std::size_t i = 0; i < codes.size(); ++i)
    {
        int code = (int)codes[i];
        if (code >= 0x80)
        {
            if (ok) why = s.filters[i] + ": " + (v5() ? reason_text(code) : std::string("refused (128)"));
            ok = false;
        }
        else if (unsub) subscriptions_.erase(s.filters[i]);
        else subscriptions_[s.filters[i]] = { s.options, s.sub_id };
    }
    if (!why.empty() && p.reason_string) why += ": " + *p.reason_string;
    call_sub_cb(s, c_.id, ok, ok ? RES_OK : RES_FAILED, std::move(codes), why);
}

void Session::on_disconnect(mqtt::Reader& r)
{
    int reason = 0;
    mqtt::Properties p;
    if (r.left() >= 1) reason = r.u8();
    if (r.left() >= 1) r.properties(p);
    reason_string_ = p.reason_string ? *p.reason_string : "";
    std::string why = "the broker disconnected: " + reason_text(reason);
    if (p.server_reference) why += " (server reference: " + *p.server_reference + ")";
    if (!reason_string_.empty()) why += ": " + reason_string_;
    connection_failed(why, reason, false);
}

void Session::handle_packet(std::uint8_t header, const std::uint8_t* body, std::size_t size)
{
    mqtt::Reader r(body, size);
    int type = header >> 4;
    if (awaiting_connack_ && type != mqtt::CONNACK) { protocol_error("the first packet was not CONNACK"); return; }
    switch (type)
    {
    case mqtt::CONNACK: on_connack(r); break;
    case mqtt::PUBLISH: on_publish(header, r); break;
    case mqtt::PUBACK: case mqtt::PUBREC: case mqtt::PUBREL: case mqtt::PUBCOMP: on_ack(type, r); break;
    case mqtt::SUBACK: on_suback(false, r); break;
    case mqtt::UNSUBACK: on_suback(true, r); break;
    case mqtt::PINGRESP: ping_out_ = false; break;
    case mqtt::DISCONNECT: on_disconnect(r); break;
    case mqtt::AUTH: connection_failed("the broker asked for enhanced authentication (AUTH), which GMMQTT does not support", -1, true); break;
    default: protocol_error("unexpected packet type " + std::to_string(type)); break;
    }
}

void Session::read_and_process()
{
    bool alive = tr_.receive(in_);  // bytes received before a close are still processed
    std::size_t pos = 0;
    while (tr_.connected())
    {
        std::uint8_t header;
        std::size_t off = 0, size = 0;
        long long total = mqtt::split(in_.data() + pos, in_.size() - pos, header, off, size);
        if (total < 0) { protocol_error("bad packet length"); return; }
        if (total == 0) break;
        if (cfg().maximum_packet_size && (std::uint64_t)total > cfg().maximum_packet_size)
        {
            protocol_error("the broker sent a packet larger than maximum_packet_size");
            return;
        }
        handle_packet(header, in_.data() + pos + off, size);
        if (!tr_.connected()) return;  // the packet closed the connection (in_ was cleared)
        pos += (std::size_t)total;
    }
    if (pos > 0 && pos <= in_.size()) in_.erase(in_.begin(), in_.begin() + (std::ptrdiff_t)pos);
    if (!alive && tr_.connected()) connection_failed(tr_.error().empty() ? "the connection was lost" : tr_.error(), -1, false);
}

int Session::next_timeout_ms() const
{
    if (state_ == S_DISCONNECTED) return -1;  // nothing to do until a command arrives
    auto now = Clock::now();
    long long best = 1000;
    auto upto = [&](Clock::time_point t) {
        long long ms = std::chrono::duration_cast<Ms>(t - now).count();
        if (ms < best) best = ms;
    };
    if (state_ == S_CONNECTING) upto(connect_deadline_);
    if (state_ == S_WAITING) upto(reconnect_at_);
    if (state_ == S_DISCONNECTING) upto(disconnect_deadline_);
    if ((state_ == S_CONNECTED || state_ == S_DISCONNECTING) && keep_alive_ > 0)
        upto(ping_out_ ? ping_sent_ + std::chrono::seconds(keep_alive_) : last_send_ + std::chrono::seconds(keep_alive_));
    return best < 0 ? 0 : (int)best;
}

void Session::run()
{
    for (;;)
    {
        bool destroy = false;
        take_commands(destroy);
        if (destroy || g_shutdown) break;

        if (want_connect_ && (state_ == S_DISCONNECTED || state_ == S_WAITING)) start_attempt();
        else want_connect_ = false;
        if (state_ == S_WAITING && Clock::now() >= reconnect_at_) start_attempt();

        if (state_ == S_CONNECTING && !tr_.connected())
        {
            auto r = tr_.step_connect();
            if (r == mqtt::Transport::Failed) connection_failed(tr_.error(), -1, false);
            else if (r == mqtt::Transport::Done)
            {
                send_connect();
                if (!broken_) read_and_process();  // bytes that came with the WebSocket answer
            }
        }
        if (state_ == S_CONNECTING && Clock::now() >= connect_deadline_)
            connection_failed("connection timed out (" + std::to_string(cfg().connect_timeout_ms) + " ms)", -1, false);

        if (state_ == S_CONNECTED || state_ == S_DISCONNECTING)
        {
            pump();
            auto now = Clock::now();
            if (keep_alive_ > 0)
            {
                if (ping_out_ && now - ping_sent_ >= std::chrono::seconds(keep_alive_))
                    connection_failed("keep-alive timeout: no answer from the broker", -1, false);
                else if (!ping_out_ && now - last_send_ >= std::chrono::seconds(keep_alive_))
                {
                    send_packet(mqtt::PINGREQ << 4, mqtt::Writer());
                    ping_out_ = true;
                    ping_sent_ = now;
                }
            }
        }
        if (state_ == S_DISCONNECTING &&
            ((queue_.empty() && inflight_.empty() && sub_wait_.empty() && sub_queue_.empty()) || Clock::now() >= disconnect_deadline_))
        {
            mqtt::Writer w;
            if (v5() && disconnect_reason_ != 0) w.u8((std::uint8_t)disconnect_reason_);
            send_packet(mqtt::DISCONNECT << 4, w);
            for (int i = 0; i < 50 && tr_.has_pending_output() && tr_.flush(); ++i)
                mqtt::wait_sockets(tr_.socket(), false, true, -1, 20);
            tr_.close();
            broken_ = false;
            cancel_everything("mqtt_disconnect was called before the broker answered");
            set_state(S_DISCONNECTED, "", disconnect_reason_);
            continue;
        }
        if (broken_)
        {
            broken_ = false;
            if (tr_.connected() || state_ == S_CONNECTING || state_ == S_CONNECTED)
                connection_failed(tr_.error().empty() ? "the connection was lost" : tr_.error(), -1, false);
            continue;
        }

        bool active = state_ == S_CONNECTING || state_ == S_CONNECTED || state_ == S_DISCONNECTING;
        std::intptr_t sock = active ? tr_.socket() : -1;
        bool want_read = active && tr_.wants_read();
        bool want_write = active && tr_.wants_write();
        int ev = mqtt::wait_sockets(sock, want_read, want_write, c_.waker.handle(), next_timeout_ms());
        if (!active || sock == -1 || !tr_.connected()) continue;
        if ((ev & mqtt::WAIT_WRITE) && tr_.has_pending_output() && !tr_.flush())
        {
            connection_failed(tr_.error(), -1, false);
            continue;
        }
        if (ev & (mqtt::WAIT_READ | mqtt::WAIT_ERROR)) read_and_process();
    }

    // Destroyed: close without DISCONNECT (the broker publishes the will) and answer every request
    tr_.close();
    cancel_everything("the client was destroyed");
    c_.exited = true;
}

void thread_main(std::shared_ptr<Client> c)
{
    Session s(*c);
    s.run();
}

int push_cmd(const std::shared_ptr<Client>& c, Cmd&& cmd)
{
    {
        std::lock_guard<std::mutex> lock(c->mtx);
        c->cmds.push_back(std::move(cmd));
    }
    c->waker.wake();
    return RES_OK;
}

bool make_pub_props(const std::optional<MqttPublishOptions>& o, PubItem& p, std::string& err)
{
    if (!o) return true;
    if (o->qos)
    {
        if (*o->qos < 0 || *o->qos > 2) { err = "qos must be 0, 1 or 2"; return false; }
        p.qos = *o->qos;
    }
    if (o->retain) p.retain = *o->retain;
    if (o->message_expiry)
    {
        std::uint32_t v;
        if (!to_u32(*o->message_expiry, v)) { err = "message_expiry must be >= 0"; return false; }
        p.props.message_expiry = v;
    }
    p.props.content_type = o->content_type;
    if (o->response_topic)
    {
        if (!mqtt::valid_topic_name(*o->response_topic, err)) { err = "response_topic: " + err; return false; }
        p.props.response_topic = o->response_topic;
    }
    p.props.correlation_data = o->correlation_data;
    if (o->payload_is_utf8) p.props.payload_format = (std::uint8_t)(*o->payload_is_utf8 ? 1 : 0);
    if (o->user_properties && !pairs_from(*o->user_properties, p.props.user, err)) return false;
    return true;
}

int publish_common(std::int32_t client, std::string_view topic, std::vector<std::uint8_t>&& payload,
                   const std::optional<MqttPublishOptions>& options, const std::optional<GMFunction>& callback, const char* fn)
{
    auto c = find_client(client);
    if (!c) return fail(RES_INVALID_CLIENT, std::string(fn) + ": unknown client " + std::to_string(client));
    std::string err;
    if (!mqtt::valid_topic_name(topic, err)) return fail(RES_INVALID_ARGUMENT, std::string(fn) + ": " + err);
    Cmd cmd;
    cmd.kind = Cmd::Publish;
    PubItem& p = cmd.pub;
    if (!make_pub_props(options, p, err)) return fail(RES_INVALID_ARGUMENT, std::string(fn) + ": " + err);
    if (payload.size() + topic.size() + 64 > mqtt::MAX_REMAINING_LENGTH) return fail(RES_TOO_LARGE, std::string(fn) + ": the payload is larger than MQTT allows (256 MB)");
    int state = c->state;
    if (c->cfg.max_queued == 0 && state != S_CONNECTED) return fail(RES_NOT_CONNECTED, std::string(fn) + ": not connected (and max_queued is 0)");
    if (c->cfg.max_queued > 0 && c->queued >= c->cfg.max_queued)
        return fail(RES_QUEUE_FULL, std::string(fn) + ": " + std::to_string(c->queued.load()) + " messages wait to be sent (max_queued)");
    p.request = next_request();
    p.topic = std::string(topic);
    p.payload = std::move(payload);
    p.cb = callback;
    ++c->queued;
    ++c->pending;
    std::int32_t id = p.request;
    push_cmd(c, std::move(cmd));
    return succeed(id);
}

int subscribe_common(std::int32_t client, std::vector<std::string>&& filters, bool unsub,
                     const std::optional<MqttSubscribeOptions>& o, const std::optional<GMFunction>& callback, const char* fn)
{
    auto c = find_client(client);
    if (!c) return fail(RES_INVALID_CLIENT, std::string(fn) + ": unknown client " + std::to_string(client));
    if (filters.empty()) return fail(RES_INVALID_ARGUMENT, std::string(fn) + ": no topic filter");
    std::string err;
    for (const auto& f : filters)
        if (!mqtt::valid_topic_filter(f, err)) return fail(RES_INVALID_ARGUMENT, std::string(fn) + ": '" + f + "': " + err);
    Cmd cmd;
    cmd.kind = Cmd::Subscribe;
    SubItem& s = cmd.sub;
    s.unsubscribe = unsub;
    if (o)
    {
        int qos = o->qos ? *o->qos : 0;
        if (qos < 0 || qos > 2) return fail(RES_INVALID_ARGUMENT, std::string(fn) + ": qos must be 0, 1 or 2");
        int rh = o->retain_handling ? (int)*o->retain_handling : 0;
        if (rh < 0 || rh > 2) return fail(RES_INVALID_ARGUMENT, std::string(fn) + ": retain_handling must be 0, 1 or 2");
        s.options = (std::uint8_t)(qos | ((o->no_local && *o->no_local) ? 0x04 : 0) |
                                   ((o->retain_as_published && *o->retain_as_published) ? 0x08 : 0) | (rh << 4));
        if (o->subscription_id)
        {
            double v = *o->subscription_id;
            if (!std::isfinite(v) || v < 1 || v > 268435455) return fail(RES_INVALID_ARGUMENT, std::string(fn) + ": subscription_id must be 1..268435455");
            if (c->cfg.version != 5) return fail(RES_UNSUPPORTED, std::string(fn) + ": subscription_id needs MQTT 5");
            s.sub_id = (std::uint32_t)v;
        }
        if (c->cfg.version != 5 && (s.options & 0x3C))
            return fail(RES_UNSUPPORTED, std::string(fn) + ": no_local, retain_as_published and retain_handling need MQTT 5");
    }
    s.filters = std::move(filters);
    s.request = next_request();
    s.cb = callback;
    std::int32_t id = s.request;
    push_cmd(c, std::move(cmd));
    return succeed(id);
}

std::vector<std::string> to_strings(const std::vector<std::string_view>& v)
{
    std::vector<std::string> out;
    out.reserve(v.size());
    for (auto s : v) out.emplace_back(s);
    return out;
}

}  // namespace

// ============================================================
// API
// ============================================================

std::string mqtt_version()
{
    return std::string("GMMQTT " GMMQTT_VERSION " (Mbed TLS ") + MBEDTLS_VERSION_STRING + ")";
}

std::string mqtt_last_error()
{
    std::lock_guard<std::mutex> lock(g_err_mtx);
    return g_last_error;
}

void mqtt_shutdown()
{
    g_shutdown = true;
    std::vector<std::shared_ptr<Client>> all;
    {
        std::lock_guard<std::mutex> lock(g_clients_mtx);
        for (auto& kv : g_clients) all.push_back(kv.second);
        g_clients.clear();
        for (auto& c : g_dying) all.push_back(c);
        g_dying.clear();
    }
    for (auto& c : all)
    {
        {
            std::lock_guard<std::mutex> lock(c->cb_mtx);
            c->silent = true;
        }
        {
            std::lock_guard<std::mutex> lock(c->mtx);
            c->destroy = true;
        }
        c->waker.wake();
    }
    for (auto& c : all)
        if (c->thread.joinable()) c->thread.join();
    {
        std::lock_guard<std::mutex> lock(g_payload_mtx);
        g_payloads.clear();
        g_payload_bytes = 0;
    }
    g_shutdown = false;  // a later mqtt_create starts afresh
}

std::int32_t mqtt_payload_read(std::int32_t payload, GMBuffer dest, std::int32_t offset)
{
    std::lock_guard<std::mutex> lock(g_payload_mtx);
    auto it = g_payloads.find(payload);
    if (it == g_payloads.end()) return -1;
    const auto& bytes = it->second.bytes;
    const std::int32_t size = (std::int32_t)bytes.size();
    if (!dest.data() || offset < 0 || (std::uint64_t)offset + bytes.size() > dest.length()) return size > 1 ? -size : -2;
    if (size > 0) std::memcpy((std::uint8_t*)dest.data() + offset, bytes.data(), bytes.size());
    g_payload_bytes -= bytes.size();
    g_payloads.erase(it);
    return size;
}

bool mqtt_payload_free(std::int32_t payload)
{
    std::lock_guard<std::mutex> lock(g_payload_mtx);
    auto it = g_payloads.find(payload);
    if (it == g_payloads.end()) return false;
    g_payload_bytes -= it->second.bytes.size();
    g_payloads.erase(it);
    return true;
}

bool mqtt_topic_matches(std::string_view filter, std::string_view topic)
{
    std::string err;
    if (!mqtt::valid_topic_filter(filter, err) || topic.empty()) return false;
    return mqtt::topic_matches(filter, topic);
}

std::int32_t mqtt_create(std::string_view url, const std::optional<MqttOptions>& options, const GMFunction& on_status, const GMFunction& on_message)
{
    std::string err;
    if (!mqtt::transport_global_init(err)) return fail(RES_FAILED, "mqtt_create: " + err);
    auto c = std::make_shared<Client>();
    if (!make_config(url, options, c->cfg, err)) return fail(RES_INVALID_ARGUMENT, "mqtt_create: " + err);
    if (!c->waker.ok()) return fail(RES_FAILED, "mqtt_create: could not make the wake-up socket");
    c->on_status = on_status;
    c->on_message = on_message;
    {
        std::lock_guard<std::mutex> lock(g_clients_mtx);
        reap_dying_locked();
        if (g_next_client >= 0x7FFFFFF0) g_next_client = 0;
        c->id = ++g_next_client;
        g_clients[c->id] = c;
    }
    c->thread = std::thread(thread_main, c);
    return succeed(c->id);
}

std::int32_t mqtt_connect(std::int32_t client)
{
    auto c = find_client(client);
    if (!c) return fail(RES_INVALID_CLIENT, "mqtt_connect: unknown client " + std::to_string(client));
    if (c->state == S_CONNECTED) return succeed();
    Cmd cmd;
    cmd.kind = Cmd::Connect;
    return succeed(push_cmd(c, std::move(cmd)));
}

std::int32_t mqtt_disconnect(std::int32_t client, std::int32_t reason_code)
{
    auto c = find_client(client);
    if (!c) return fail(RES_INVALID_CLIENT, "mqtt_disconnect: unknown client " + std::to_string(client));
    if (reason_code < 0 || reason_code > 255) return fail(RES_INVALID_ARGUMENT, "mqtt_disconnect: reason_code must be 0..255 (0 normal, 4 with will)");
    Cmd cmd;
    cmd.kind = Cmd::Disconnect;
    cmd.reason = reason_code;
    return succeed(push_cmd(c, std::move(cmd)));
}

std::int32_t mqtt_destroy(std::int32_t client)
{
    std::shared_ptr<Client> c;
    {
        std::lock_guard<std::mutex> lock(g_clients_mtx);
        auto it = g_clients.find(client);
        if (it == g_clients.end()) return fail(RES_INVALID_CLIENT, "mqtt_destroy: unknown client " + std::to_string(client));
        c = it->second;
        g_clients.erase(it);
        g_dying.push_back(c);
        reap_dying_locked();
    }
    {
        std::lock_guard<std::mutex> lock(c->cb_mtx);
        c->silent = true;
    }
    {
        std::lock_guard<std::mutex> lock(c->mtx);
        c->destroy = true;
    }
    c->waker.wake();
    return succeed();
}

std::int32_t mqtt_get_state(std::int32_t client)
{
    auto c = find_client(client);
    if (!c) return fail(RES_INVALID_CLIENT, "mqtt_get_state: unknown client " + std::to_string(client));
    return succeed(c->state);
}

bool mqtt_is_connected(std::int32_t client)
{
    auto c = find_client(client);
    return c && c->state == S_CONNECTED;
}

std::int32_t mqtt_get_pending(std::int32_t client)
{
    auto c = find_client(client);
    if (!c) return fail(RES_INVALID_CLIENT, "mqtt_get_pending: unknown client " + std::to_string(client));
    return succeed(std::max(0, c->pending.load()));
}

std::int32_t mqtt_publish(std::int32_t client, std::string_view topic, std::string_view payload, const std::optional<MqttPublishOptions>& options,
                          const std::optional<GMFunction>& callback)
{
    return publish_common(client, topic, std::vector<std::uint8_t>(payload.begin(), payload.end()), options, callback, "mqtt_publish");
}

std::int32_t mqtt_publish_buffer(std::int32_t client, std::string_view topic, GMBuffer buffer, std::int32_t offset, std::int32_t size,
                                 const std::optional<MqttPublishOptions>& options, const std::optional<GMFunction>& callback)
{
    if (!buffer.data() || offset < 0 || size < 0 || (std::uint64_t)offset + (std::uint64_t)size > buffer.length())
        return fail(RES_INVALID_ARGUMENT, "mqtt_publish_buffer: offset / size are outside the buffer");
    const std::uint8_t* p = (const std::uint8_t*)buffer.data() + offset;
    return publish_common(client, topic, std::vector<std::uint8_t>(p, p + size), options, callback, "mqtt_publish_buffer");
}

std::int32_t mqtt_subscribe(std::int32_t client, std::string_view filter, const std::optional<MqttSubscribeOptions>& options,
                            const std::optional<GMFunction>& callback)
{
    return subscribe_common(client, { std::string(filter) }, false, options, callback, "mqtt_subscribe");
}

std::int32_t mqtt_subscribe_multiple(std::int32_t client, const std::vector<std::string_view>& filters, const std::optional<MqttSubscribeOptions>& options,
                                     const std::optional<GMFunction>& callback)
{
    return subscribe_common(client, to_strings(filters), false, options, callback, "mqtt_subscribe_multiple");
}

std::int32_t mqtt_unsubscribe(std::int32_t client, std::string_view filter, const std::optional<GMFunction>& callback)
{
    return subscribe_common(client, { std::string(filter) }, true, std::nullopt, callback, "mqtt_unsubscribe");
}

std::int32_t mqtt_unsubscribe_multiple(std::int32_t client, const std::vector<std::string_view>& filters, const std::optional<GMFunction>& callback)
{
    return subscribe_common(client, to_strings(filters), true, std::nullopt, callback, "mqtt_unsubscribe_multiple");
}
