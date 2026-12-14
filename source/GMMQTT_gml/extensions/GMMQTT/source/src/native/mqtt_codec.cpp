// GMMQTT: MQTT 3.1.1 / 5.0 packet encoding and decoding (no I/O).
#include "mqtt_codec.h"

namespace mqtt
{

void Writer::varint(std::uint32_t v)
{
    do
    {
        std::uint8_t b = (std::uint8_t)(v % 128);
        v /= 128;
        if (v > 0) b |= 0x80;
        bytes.push_back(b);
    } while (v > 0);
}

void Writer::properties(const Properties& p)
{
    Writer w;
    if (p.payload_format) { w.u8(0x01); w.u8(*p.payload_format); }
    if (p.message_expiry) { w.u8(0x02); w.u32(*p.message_expiry); }
    if (p.content_type) { w.u8(0x03); w.str(*p.content_type); }
    if (p.response_topic) { w.u8(0x08); w.str(*p.response_topic); }
    if (p.correlation_data) { w.u8(0x09); w.str(*p.correlation_data); }
    for (auto id : p.subscription_ids) { w.u8(0x0B); w.varint(id); }
    if (p.session_expiry) { w.u8(0x11); w.u32(*p.session_expiry); }
    if (p.auth_method) { w.u8(0x15); w.str(*p.auth_method); }
    if (p.auth_data) { w.u8(0x16); w.str(*p.auth_data); }
    if (p.request_problem_info) { w.u8(0x17); w.u8(*p.request_problem_info); }
    if (p.will_delay) { w.u8(0x18); w.u32(*p.will_delay); }
    if (p.request_response_info) { w.u8(0x19); w.u8(*p.request_response_info); }
    if (p.reason_string) { w.u8(0x1F); w.str(*p.reason_string); }
    if (p.receive_maximum) { w.u8(0x21); w.u16(*p.receive_maximum); }
    if (p.topic_alias_maximum) { w.u8(0x22); w.u16(*p.topic_alias_maximum); }
    if (p.topic_alias) { w.u8(0x23); w.u16(*p.topic_alias); }
    for (const auto& kv : p.user) { w.u8(0x26); w.str(kv.first); w.str(kv.second); }
    if (p.maximum_packet_size) { w.u8(0x27); w.u32(*p.maximum_packet_size); }
    varint((std::uint32_t)w.bytes.size());
    raw(w.bytes.data(), w.bytes.size());
}

std::uint8_t Reader::u8()
{
    if (left() < 1) { ok = false; return 0; }
    return p_[pos_++];
}

std::uint16_t Reader::u16()
{
    if (left() < 2) { ok = false; pos_ = n_; return 0; }
    std::uint16_t v = (std::uint16_t)((p_[pos_] << 8) | p_[pos_ + 1]);
    pos_ += 2;
    return v;
}

std::uint32_t Reader::u32()
{
    std::uint32_t hi = u16();
    std::uint32_t lo = u16();
    return (hi << 16) | lo;
}

std::uint32_t Reader::varint()
{
    std::uint32_t v = 0, mul = 1;
    for (int i = 0; i < 4; ++i)
    {
        std::uint8_t b = u8();
        if (!ok) return 0;
        v += (std::uint32_t)(b & 0x7F) * mul;
        if (!(b & 0x80)) return v;
        mul *= 128;
    }
    ok = false;
    return 0;
}

std::string Reader::str()
{
    std::uint16_t n = u16();
    if (!ok || n > left()) { ok = false; pos_ = n_; return {}; }
    std::string s((const char*)p_ + pos_, n);
    pos_ += n;
    return s;
}

bool Reader::properties(Properties& out)
{
    std::uint32_t len = varint();
    if (!ok || len > left()) { ok = false; return false; }
    Reader r(p_ + pos_, len);
    pos_ += len;
    while (r.ok && r.left() > 0)
    {
        std::uint32_t id = r.varint();
        switch (id)
        {
        case 0x01: out.payload_format = r.u8(); break;
        case 0x02: out.message_expiry = r.u32(); break;
        case 0x03: out.content_type = r.str(); break;
        case 0x08: out.response_topic = r.str(); break;
        case 0x09: out.correlation_data = r.str(); break;
        case 0x0B: out.subscription_ids.push_back(r.varint()); break;
        case 0x11: out.session_expiry = r.u32(); break;
        case 0x12: out.assigned_client_id = r.str(); break;
        case 0x13: out.server_keep_alive = r.u16(); break;
        case 0x15: out.auth_method = r.str(); break;
        case 0x16: out.auth_data = r.str(); break;
        case 0x17: out.request_problem_info = r.u8(); break;
        case 0x18: out.will_delay = r.u32(); break;
        case 0x19: out.request_response_info = r.u8(); break;
        case 0x1A: out.response_info = r.str(); break;
        case 0x1C: out.server_reference = r.str(); break;
        case 0x1F: out.reason_string = r.str(); break;
        case 0x21: out.receive_maximum = r.u16(); break;
        case 0x22: out.topic_alias_maximum = r.u16(); break;
        case 0x23: out.topic_alias = r.u16(); break;
        case 0x24: out.maximum_qos = r.u8(); break;
        case 0x25: out.retain_available = r.u8(); break;
        case 0x26: { std::string k = r.str(); std::string v = r.str(); out.user.emplace_back(std::move(k), std::move(v)); break; }
        case 0x27: out.maximum_packet_size = r.u32(); break;
        case 0x28: out.wildcard_available = r.u8(); break;
        case 0x29: out.sub_ids_available = r.u8(); break;
        case 0x2A: out.shared_available = r.u8(); break;
        default: r.ok = false; break;  // unknown property: malformed packet
        }
    }
    if (!r.ok) ok = false;
    return ok;
}

std::vector<std::uint8_t> frame(std::uint8_t header, const std::vector<std::uint8_t>& body)
{
    Writer w;
    w.bytes.reserve(body.size() + 5);
    w.u8(header);
    w.varint((std::uint32_t)body.size());
    w.raw(body.data(), body.size());
    return std::move(w.bytes);
}

long long split(const std::uint8_t* data, std::size_t n, std::uint8_t& header, std::size_t& body_offset, std::size_t& body_size)
{
    if (n < 2) return 0;
    header = data[0];
    std::uint32_t len = 0, mul = 1;
    std::size_t i = 1;
    for (;; ++i)
    {
        if (i > 4) return -1;
        if (i >= n) return 0;
        std::uint8_t b = data[i];
        len += (std::uint32_t)(b & 0x7F) * mul;
        mul *= 128;
        if (!(b & 0x80)) break;
    }
    body_offset = i + 1;
    body_size = len;
    if (n < body_offset + body_size) return 0;
    return (long long)(body_offset + body_size);
}

bool valid_utf8(const std::uint8_t* p, std::size_t n, bool allow_nul)
{
    std::size_t i = 0;
    while (i < n)
    {
        std::uint8_t c = p[i];
        if (c < 0x80)
        {
            if (c == 0 && !allow_nul) return false;
            ++i;
            continue;
        }
        std::size_t extra;
        std::uint32_t cp;
        if ((c & 0xE0) == 0xC0) { extra = 1; cp = c & 0x1F; }
        else if ((c & 0xF0) == 0xE0) { extra = 2; cp = c & 0x0F; }
        else if ((c & 0xF8) == 0xF0) { extra = 3; cp = c & 0x07; }
        else return false;
        if (i + extra >= n) return false;
        for (std::size_t k = 1; k <= extra; ++k)
        {
            std::uint8_t cc = p[i + k];
            if ((cc & 0xC0) != 0x80) return false;
            cp = (cp << 6) | (cc & 0x3F);
        }
        if ((extra == 1 && cp < 0x80) || (extra == 2 && cp < 0x800) || (extra == 3 && cp < 0x10000)) return false;  // overlong
        if (cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) return false;
        i += extra + 1;
    }
    return true;
}

bool valid_topic_name(std::string_view topic, std::string& err)
{
    if (topic.empty()) { err = "the topic is empty"; return false; }
    if (topic.size() > 65535) { err = "the topic is longer than 65535 bytes"; return false; }
    if (topic.find_first_of("+#") != std::string_view::npos) { err = "a topic to publish to can't hold + or #"; return false; }
    if (!valid_utf8((const std::uint8_t*)topic.data(), topic.size(), false)) { err = "the topic is not valid UTF-8 (or holds a 0 byte)"; return false; }
    return true;
}

bool valid_topic_filter(std::string_view filter, std::string& err)
{
    if (filter.empty()) { err = "the topic filter is empty"; return false; }
    if (filter.size() > 65535) { err = "the topic filter is longer than 65535 bytes"; return false; }
    if (!valid_utf8((const std::uint8_t*)filter.data(), filter.size(), false)) { err = "the topic filter is not valid UTF-8 (or holds a 0 byte)"; return false; }
    std::size_t start = 0;
    for (;;)
    {
        std::size_t end = filter.find('/', start);
        std::string_view level = filter.substr(start, end == std::string_view::npos ? std::string_view::npos : end - start);
        if (level.find('#') != std::string_view::npos)
        {
            if (level != "#" || end != std::string_view::npos) { err = "# must be a whole level, and the last one"; return false; }
        }
        if (level.find('+') != std::string_view::npos && level != "+") { err = "+ must be a whole level"; return false; }
        if (end == std::string_view::npos) break;
        start = end + 1;
    }
    return true;
}

bool topic_matches(std::string_view filter, std::string_view topic)
{
    // A shared subscription matches like its filter
    if (filter.substr(0, 7) == "$share/")
    {
        std::size_t slash = filter.find('/', 7);
        if (slash == std::string_view::npos) return false;
        filter = filter.substr(slash + 1);
    }
    if (filter.empty() || topic.empty()) return false;
    // Topics starting with $ are matched only by filters that start with $ too
    if (topic[0] == '$' && (filter[0] == '+' || filter[0] == '#')) return false;
    std::size_t fi = 0, ti = 0;
    for (;;)
    {
        std::size_t fe = filter.find('/', fi);
        std::string_view fl = filter.substr(fi, fe == std::string_view::npos ? std::string_view::npos : fe - fi);
        if (fl == "#") return true;  // matches the parent level too ("a/#" matches "a")
        if (ti > topic.size()) return false;
        std::size_t te = topic.find('/', ti);
        std::string_view tl = topic.substr(ti, te == std::string_view::npos ? std::string_view::npos : te - ti);
        if (fl != "+" && fl != tl) return false;
        bool f_last = fe == std::string_view::npos, t_last = te == std::string_view::npos;
        if (f_last && t_last) return true;
        if (t_last)
        {
            // topic ended: only a remaining "/#" matches
            return !f_last && filter.substr(fe + 1) == "#";
        }
        if (f_last) return false;
        fi = fe + 1;
        ti = te + 1;
    }
}

const char* reason_name(int code)
{
    switch (code)
    {
    case 0x00: return "Success";
    case 0x01: return "Granted QoS 1";
    case 0x02: return "Granted QoS 2";
    case 0x04: return "Disconnect with will message";
    case 0x10: return "No matching subscribers";
    case 0x11: return "No subscription existed";
    case 0x18: return "Continue authentication";
    case 0x19: return "Re-authenticate";
    case 0x80: return "Unspecified error";
    case 0x81: return "Malformed packet";
    case 0x82: return "Protocol error";
    case 0x83: return "Implementation specific error";
    case 0x84: return "Unsupported protocol version";
    case 0x85: return "Client identifier not valid";
    case 0x86: return "Bad user name or password";
    case 0x87: return "Not authorized";
    case 0x88: return "Server unavailable";
    case 0x89: return "Server busy";
    case 0x8A: return "Banned";
    case 0x8B: return "Server shutting down";
    case 0x8C: return "Bad authentication method";
    case 0x8D: return "Keep alive timeout";
    case 0x8E: return "Session taken over";
    case 0x8F: return "Topic filter invalid";
    case 0x90: return "Topic name invalid";
    case 0x91: return "Packet identifier in use";
    case 0x92: return "Packet identifier not found";
    case 0x93: return "Receive maximum exceeded";
    case 0x94: return "Topic alias invalid";
    case 0x95: return "Packet too large";
    case 0x96: return "Message rate too high";
    case 0x97: return "Quota exceeded";
    case 0x98: return "Administrative action";
    case 0x99: return "Payload format invalid";
    case 0x9A: return "Retain not supported";
    case 0x9B: return "QoS not supported";
    case 0x9C: return "Use another server";
    case 0x9D: return "Server moved";
    case 0x9E: return "Shared subscriptions not supported";
    case 0x9F: return "Connection rate exceeded";
    case 0xA0: return "Maximum connect time";
    case 0xA1: return "Subscription identifiers not supported";
    case 0xA2: return "Wildcard subscriptions not supported";
    default: return "Unknown reason";
    }
}

const char* connack_v311_name(int code)
{
    switch (code)
    {
    case 0: return "Connection accepted";
    case 1: return "Unacceptable protocol version";
    case 2: return "Identifier rejected";
    case 3: return "Server unavailable";
    case 4: return "Bad user name or password";
    case 5: return "Not authorized";
    default: return "Unknown return code";
    }
}

}  // namespace mqtt
