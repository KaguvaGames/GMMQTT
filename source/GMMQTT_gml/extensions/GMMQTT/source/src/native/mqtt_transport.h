// GMMQTT: the byte stream under MQTT: TCP, TLS (Mbed TLS) and WebSocket framing, all non-blocking, driven by one
// network thread per client. Used by GMMQTT_native.cpp.
#pragma once

#include <chrono>
#include <cstddef>
#include <cstdint>
#include <memory>
#include <string>
#include <vector>

namespace mqtt
{

using Clock = std::chrono::steady_clock;

// mqtt://host:port, mqtts://, ws://host:port/path, wss://
struct Url
{
    bool tls = false;
    bool websocket = false;
    std::string host;  // without [] for IPv6
    int port = 0;
    std::string path;  // WebSocket path, "/mqtt" by default
};
bool parse_url(const std::string& text, Url& out, std::string& err);

struct TlsOptions
{
    bool verify = true;
    std::string ca_pem;       // "" = system roots
    std::string cert_pem;
    std::string key_pem;
    std::string key_password;
    std::string server_name;  // "" = the URL's host
};

// Process-wide set-up (PSA crypto, the random generator, Windows mutexes): call before any other function here
bool transport_global_init(std::string& err);
void transport_global_shutdown();
// Cryptographically strong random bytes (thread-safe)
void random_bytes(void* out, std::size_t n);

// Waits until `sock` is readable / writable (when asked), `wake_sock` is readable, or timeout_ms passes (-1 = no limit;
// either socket may be -1). Returns WAIT_* bits
enum { WAIT_READ = 1, WAIT_WRITE = 2, WAIT_WAKE = 4, WAIT_ERROR = 8 };
int wait_sockets(std::intptr_t sock, bool want_read, bool want_write, std::intptr_t wake_sock, int timeout_ms);

// A loopback UDP socket the GML thread writes to, to wake the network thread out of its wait
class Waker
{
public:
    Waker();
    ~Waker();
    bool ok() const;
    void wake();
    void drain();
    std::intptr_t handle() const { return (std::intptr_t)sock_; }

private:
    std::intptr_t sock_;
};

// One connection. Steps (each non-blocking, call again while it returns Pending):
//   start() -> step_connect() until Done -> then send()/receive() of MQTT bytes
class Transport
{
public:
    enum Result { Done = 0, Pending = 1, Failed = 2 };

    Transport();
    ~Transport();
    Transport(const Transport&) = delete;
    Transport& operator=(const Transport&) = delete;

    // Resolves the host (blocking, on the network thread) and prepares TLS. Failed: error() says why
    Result start(const Url& url, const TlsOptions& tls);
    // Advances TCP connect, TLS hand-shake and WebSocket upgrade
    Result step_connect();
    bool connected() const { return phase_ == Phase::Open; }

    // Queues MQTT bytes (framed for WebSocket when needed) and writes what the socket takes
    bool send(const std::vector<std::uint8_t>& mqtt_bytes);
    // Writes queued bytes. false on a broken connection
    bool flush();
    bool has_pending_output() const;
    // Reads what is available and appends the MQTT bytes to `out`. false on a closed or broken connection
    bool receive(std::vector<std::uint8_t>& out);

    // What to wait for (after step_connect / flush / receive)
    bool wants_read() const;
    bool wants_write() const;
    std::intptr_t socket() const { return (std::intptr_t)sock_; }

    void close();
    const std::string& error() const { return error_; }
    // For WebSocket close frames: the code the broker sent (0 = none)
    int ws_close_code() const { return ws_close_code_; }

private:
    enum class Phase { Idle, TcpConnecting, TlsHandshake, WsHandshake, Open, Closed };

    bool next_address();
    Result tcp_step();
    Result tls_step();
    Result ws_step();
    bool raw_write(const std::uint8_t* p, std::size_t n, std::size_t& written);  // plain or TLS
    int raw_read(std::uint8_t* p, std::size_t n);  // >0 bytes, 0 would block, -1 closed / error
    bool process_ws_input(std::vector<std::uint8_t>& out);
    void queue_ws_frame(int opcode, const std::uint8_t* p, std::size_t n);
    bool verify_apple_trust();

    Url url_;
    TlsOptions tls_opts_;
    Phase phase_ = Phase::Idle;
    std::intptr_t sock_;
    std::vector<std::vector<std::uint8_t>> addrs_;  // sockaddr blobs
    std::size_t addr_index_ = 0;
    std::string error_;
    std::vector<std::uint8_t> out_;  // bytes waiting to go out (WebSocket frames already built)
    std::size_t out_pos_ = 0;
    bool want_read_ = false, want_write_ = false;

    struct Tls;
    std::unique_ptr<Tls> tls_;

    std::string ws_key_;
    std::vector<std::uint8_t> ws_in_;  // raw WebSocket bytes not parsed yet
    std::vector<std::uint8_t> ws_msg_;
    int ws_close_code_ = 0;
};

}  // namespace mqtt
