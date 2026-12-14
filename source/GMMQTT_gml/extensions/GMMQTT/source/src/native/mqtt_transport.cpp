// GMMQTT: TCP, TLS (Mbed TLS) and WebSocket transport. See mqtt_transport.h.
#ifdef _WIN32
    #ifndef NOMINMAX
        #define NOMINMAX
    #endif
    #ifndef WIN32_LEAN_AND_MEAN
        #define WIN32_LEAN_AND_MEAN
    #endif
    #include <winsock2.h>
    #include <ws2tcpip.h>
    #include <windows.h>
    #include <wincrypt.h>
#else
    #include <arpa/inet.h>
    #include <cerrno>
    #include <fcntl.h>
    #include <netdb.h>
    #include <netinet/in.h>
    #include <netinet/tcp.h>
    #include <poll.h>
    #include <sys/socket.h>
    #include <sys/types.h>
    #include <unistd.h>
#endif

#ifdef __APPLE__
    #include <CoreFoundation/CoreFoundation.h>
    #include <Security/Security.h>
#endif

#include "mqtt_transport.h"

#include <mbedtls/base64.h>
#include <mbedtls/ctr_drbg.h>
#include <mbedtls/entropy.h>
#include <mbedtls/error.h>
#include <mbedtls/pk.h>
#include <mbedtls/sha1.h>
#include <mbedtls/ssl.h>
#include <mbedtls/threading.h>
#include <mbedtls/x509_crt.h>
#include <psa/crypto.h>

#include <algorithm>
#include <cctype>
#include <cstring>
#include <fstream>
#include <mutex>
#include <sstream>

namespace mqtt
{

namespace
{

#ifdef _WIN32
using sock_t = SOCKET;
constexpr std::intptr_t NO_SOCKET = (std::intptr_t)INVALID_SOCKET;
int last_sock_error() { return WSAGetLastError(); }
bool would_block(int e) { return e == WSAEWOULDBLOCK || e == WSAEINPROGRESS || e == WSAEINTR; }
void close_socket(std::intptr_t s) { if (s != NO_SOCKET) closesocket((sock_t)s); }
#else
using sock_t = int;
constexpr std::intptr_t NO_SOCKET = -1;
int last_sock_error() { return errno; }
bool would_block(int e) { return e == EWOULDBLOCK || e == EAGAIN || e == EINPROGRESS || e == EINTR; }
void close_socket(std::intptr_t s) { if (s != NO_SOCKET) ::close((sock_t)s); }
#endif

#if defined(MSG_NOSIGNAL)
constexpr int SEND_FLAGS = MSG_NOSIGNAL;
#else
constexpr int SEND_FLAGS = 0;
#endif

std::string sock_error_text(int e)
{
#ifdef _WIN32
    switch (e)
    {
    case WSAECONNREFUSED: return "connection refused";
    case WSAETIMEDOUT: return "connection timed out";
    case WSAEHOSTUNREACH: return "host unreachable";
    case WSAENETUNREACH: return "network unreachable";
    case WSAECONNRESET: return "connection reset by the broker";
    case WSAECONNABORTED: return "connection aborted";
    default: break;
    }
    char buf[256] = { 0 };
    FormatMessageA(FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS, nullptr, (DWORD)e, 0, buf, sizeof(buf), nullptr);
    std::string s(buf);
    while (!s.empty() && (s.back() == '\n' || s.back() == '\r' || s.back() == '.')) s.pop_back();
    return s.empty() ? "socket error " + std::to_string(e) : s + " (" + std::to_string(e) + ")";
#else
    switch (e)
    {
    case ECONNREFUSED: return "connection refused";
    case ETIMEDOUT: return "connection timed out";
    case EHOSTUNREACH: return "host unreachable";
    case ENETUNREACH: return "network unreachable";
    case ECONNRESET: return "connection reset by the broker";
    case EPIPE: return "connection closed by the broker";
    default: return std::string(std::strerror(e)) + " (" + std::to_string(e) + ")";
    }
#endif
}

bool set_nonblocking(std::intptr_t s)
{
#ifdef _WIN32
    u_long on = 1;
    return ioctlsocket((sock_t)s, FIONBIO, &on) == 0;
#else
    int fl = fcntl((sock_t)s, F_GETFL, 0);
    return fl >= 0 && fcntl((sock_t)s, F_SETFL, fl | O_NONBLOCK) == 0;
#endif
}

std::string tls_error_text(int code)
{
    char buf[200] = { 0 };
    // Mbed TLS has no text for the socket codes our BIO returns (MBEDTLS_NET_C is off)
    if (code == -0x004C) std::snprintf(buf, sizeof(buf), "the connection was reset (the broker may need a client certificate)");
    else if (code == -0x004E) std::snprintf(buf, sizeof(buf), "could not send on the socket");
    else mbedtls_strerror(code, buf, sizeof(buf));
    return std::string(buf) + " (-0x" + [](int c) {
        char h[16];
        std::snprintf(h, sizeof(h), "%04X", (unsigned)(-c));
        return std::string(h);
    }(code) + ")";
}

// ------------------------------------------------------------
// Process-wide state
// ------------------------------------------------------------
std::mutex g_init_mtx;
bool g_inited = false;
mbedtls_entropy_context g_entropy;
mbedtls_ctr_drbg_context g_drbg;
std::mutex g_roots_mtx;
bool g_roots_loaded = false;
mbedtls_x509_crt g_roots;  // the system's trusted roots (not used on Apple platforms: Security checks there)
int g_roots_count = 0;

#ifdef _WIN32
void win_mutex_init(mbedtls_threading_mutex_t* m)
{
    InitializeSRWLock((PSRWLOCK)&m->lock);
    m->is_valid = 1;
}
void win_mutex_free(mbedtls_threading_mutex_t* m) { m->is_valid = 0; }
int win_mutex_lock(mbedtls_threading_mutex_t* m)
{
    if (!m || !m->is_valid) return MBEDTLS_ERR_THREADING_BAD_INPUT_DATA;
    AcquireSRWLockExclusive((PSRWLOCK)&m->lock);
    return 0;
}
int win_mutex_unlock(mbedtls_threading_mutex_t* m)
{
    if (!m || !m->is_valid) return MBEDTLS_ERR_THREADING_BAD_INPUT_DATA;
    ReleaseSRWLockExclusive((PSRWLOCK)&m->lock);
    return 0;
}
#endif

#ifndef __APPLE__  // Apple: Security.framework checks the chain (verify_apple_trust)
// Loads the system's trusted roots once (Windows store, Linux bundle, Android folders)
int load_system_roots()
{
    std::lock_guard<std::mutex> lock(g_roots_mtx);
    if (g_roots_loaded) return g_roots_count;
    g_roots_loaded = true;
    mbedtls_x509_crt_init(&g_roots);
#if defined(_WIN32)
    const wchar_t* stores[] = { L"ROOT", L"CA" };
    for (const wchar_t* name : stores)
    {
        HCERTSTORE store = CertOpenSystemStoreW(0, name);
        if (!store) continue;
        PCCERT_CONTEXT ctx = nullptr;
        while ((ctx = CertEnumCertificatesInStore(store, ctx)) != nullptr)
        {
            if (mbedtls_x509_crt_parse_der(&g_roots, ctx->pbCertEncoded, ctx->cbCertEncoded) == 0) ++g_roots_count;
        }
        CertCloseStore(store, 0);
    }
#elif defined(__ANDROID__)
    const char* dirs[] = { "/apex/com.android.conscrypt/cacerts", "/system/etc/security/cacerts" };
    for (const char* d : dirs)
    {
        int before = g_roots_count;
        int r = mbedtls_x509_crt_parse_path(&g_roots, d);
        if (r >= 0)
        {
            int n = 0;
            for (const mbedtls_x509_crt* c = &g_roots; c && c->raw.len; c = c->next) ++n;
            g_roots_count = n;
        }
        if (g_roots_count > before) break;  // the first folder that has them is the current set
    }
#elif !defined(__APPLE__)
    const char* files[] = { "/etc/ssl/certs/ca-certificates.crt", "/etc/pki/tls/certs/ca-bundle.crt", "/etc/ssl/ca-bundle.pem",
                            "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem", "/etc/ssl/cert.pem" };
    for (const char* f : files)
    {
        if (mbedtls_x509_crt_parse_file(&g_roots, f) >= 0)
        {
            int n = 0;
            for (const mbedtls_x509_crt* c = &g_roots; c && c->raw.len; c = c->next) ++n;
            g_roots_count = n;
            if (n > 0) break;
        }
    }
    if (g_roots_count == 0 && mbedtls_x509_crt_parse_path(&g_roots, "/etc/ssl/certs") >= 0)
    {
        int n = 0;
        for (const mbedtls_x509_crt* c = &g_roots; c && c->raw.len; c = c->next) ++n;
        g_roots_count = n;
    }
#endif
    return g_roots_count;
}
#endif

int bio_send(void* ctx, const unsigned char* buf, size_t len);
int bio_recv(void* ctx, unsigned char* buf, size_t len);

bool iequals_prefix(const std::string& line, const char* name)
{
    std::size_t n = std::strlen(name);
    if (line.size() < n) return false;
    for (std::size_t i = 0; i < n; ++i)
        if (std::tolower((unsigned char)line[i]) != std::tolower((unsigned char)name[i])) return false;
    return true;
}

}  // namespace

// ============================================================
// Global
// ============================================================

bool transport_global_init(std::string& err)
{
    std::lock_guard<std::mutex> lock(g_init_mtx);
    if (g_inited) return true;
#ifdef _WIN32
    WSADATA wsa;
    if (WSAStartup(MAKEWORD(2, 2), &wsa) != 0) { err = "WSAStartup failed"; return false; }
    mbedtls_threading_set_alt(win_mutex_init, win_mutex_free, win_mutex_lock, win_mutex_unlock);
#endif
    mbedtls_entropy_init(&g_entropy);
    mbedtls_ctr_drbg_init(&g_drbg);
    const char* pers = "GMMQTT";
    int r = mbedtls_ctr_drbg_seed(&g_drbg, mbedtls_entropy_func, &g_entropy, (const unsigned char*)pers, std::strlen(pers));
    if (r != 0) { err = "random generator: " + tls_error_text(r); return false; }
    psa_status_t ps = psa_crypto_init();
    if (ps != PSA_SUCCESS) { err = "psa_crypto_init failed (" + std::to_string((int)ps) + ")"; return false; }
    g_inited = true;
    return true;
}

void transport_global_shutdown()
{
    std::lock_guard<std::mutex> lock(g_init_mtx);
    if (!g_inited) return;
    {
        std::lock_guard<std::mutex> rl(g_roots_mtx);
        if (g_roots_loaded) mbedtls_x509_crt_free(&g_roots);
        g_roots_loaded = false;
        g_roots_count = 0;
    }
    mbedtls_psa_crypto_free();
    mbedtls_ctr_drbg_free(&g_drbg);
    mbedtls_entropy_free(&g_entropy);
#ifdef _WIN32
    mbedtls_threading_free_alt();
    WSACleanup();
#endif
    g_inited = false;
}

void random_bytes(void* out, std::size_t n)
{
    // ctr_drbg is thread-safe with MBEDTLS_THREADING_C
    mbedtls_ctr_drbg_random(&g_drbg, (unsigned char*)out, n);
}

int wait_sockets(std::intptr_t sock, bool want_read, bool want_write, std::intptr_t wake_sock, int timeout_ms)
{
    int res = 0;
#ifdef _WIN32
    fd_set rd, wr, ex;
    FD_ZERO(&rd); FD_ZERO(&wr); FD_ZERO(&ex);
    if (sock != NO_SOCKET)
    {
        if (want_read) FD_SET((sock_t)sock, &rd);
        if (want_write) FD_SET((sock_t)sock, &wr);
        FD_SET((sock_t)sock, &ex);
    }
    if (wake_sock != NO_SOCKET) FD_SET((sock_t)wake_sock, &rd);
    if (rd.fd_count == 0 && wr.fd_count == 0 && ex.fd_count == 0)
    {
        Sleep(timeout_ms < 0 ? 100 : (DWORD)timeout_ms);
        return 0;
    }
    timeval tv;
    tv.tv_sec = timeout_ms < 0 ? 3600 : timeout_ms / 1000;
    tv.tv_usec = timeout_ms < 0 ? 0 : (timeout_ms % 1000) * 1000;
    int n = select(0, &rd, &wr, &ex, &tv);
    if (n <= 0) return 0;
    if (sock != NO_SOCKET)
    {
        if (FD_ISSET((sock_t)sock, &rd)) res |= WAIT_READ;
        if (FD_ISSET((sock_t)sock, &wr)) res |= WAIT_WRITE;
        if (FD_ISSET((sock_t)sock, &ex)) res |= WAIT_ERROR;
    }
    if (wake_sock != NO_SOCKET && FD_ISSET((sock_t)wake_sock, &rd)) res |= WAIT_WAKE;
#else
    pollfd fds[2];
    int count = 0, si = -1, wi = -1;
    if (sock != NO_SOCKET)
    {
        fds[count].fd = (int)sock;
        fds[count].events = (short)((want_read ? POLLIN : 0) | (want_write ? POLLOUT : 0));
        fds[count].revents = 0;
        si = count++;
    }
    if (wake_sock != NO_SOCKET)
    {
        fds[count].fd = (int)wake_sock;
        fds[count].events = POLLIN;
        fds[count].revents = 0;
        wi = count++;
    }
    int n = poll(fds, (nfds_t)count, timeout_ms);
    if (n <= 0) return 0;
    if (si >= 0)
    {
        if (fds[si].revents & POLLIN) res |= WAIT_READ;
        if (fds[si].revents & POLLOUT) res |= WAIT_WRITE;
        if (fds[si].revents & (POLLERR | POLLHUP | POLLNVAL)) res |= WAIT_ERROR | (want_read ? WAIT_READ : 0);
    }
    if (wi >= 0 && (fds[wi].revents & POLLIN)) res |= WAIT_WAKE;
#endif
    return res;
}

// ============================================================
// URL
// ============================================================

bool parse_url(const std::string& text, Url& out, std::string& err)
{
    out = Url{};
    std::size_t sep = text.find("://");
    if (sep == std::string::npos) { err = "the URL needs a scheme: mqtt://, mqtts://, ws:// or wss://"; return false; }
    std::string scheme = text.substr(0, sep);
    std::transform(scheme.begin(), scheme.end(), scheme.begin(), [](unsigned char c) { return (char)std::tolower(c); });
    int def_port;
    if (scheme == "mqtt" || scheme == "tcp") { def_port = 1883; }
    else if (scheme == "mqtts" || scheme == "ssl" || scheme == "tls" || scheme == "mqtt+ssl") { out.tls = true; def_port = 8883; }
    else if (scheme == "ws") { out.websocket = true; def_port = 80; }
    else if (scheme == "wss") { out.websocket = out.tls = true; def_port = 443; }
    else { err = "unknown URL scheme '" + scheme + "' (mqtt, mqtts, ws or wss)"; return false; }

    std::string rest = text.substr(sep + 3);
    std::size_t slash = rest.find('/');
    std::string hostport = slash == std::string::npos ? rest : rest.substr(0, slash);
    out.path = slash == std::string::npos ? std::string() : rest.substr(slash);
    if (hostport.find('@') != std::string::npos) { err = "put the user name and password in MqttOptions, not in the URL"; return false; }
    std::string port_text;
    if (!hostport.empty() && hostport[0] == '[')
    {
        std::size_t close = hostport.find(']');
        if (close == std::string::npos) { err = "bad IPv6 address in the URL"; return false; }
        out.host = hostport.substr(1, close - 1);
        if (close + 1 < hostport.size())
        {
            if (hostport[close + 1] != ':') { err = "bad URL after the IPv6 address"; return false; }
            port_text = hostport.substr(close + 2);
        }
    }
    else
    {
        std::size_t colon = hostport.rfind(':');
        if (colon != std::string::npos)
        {
            out.host = hostport.substr(0, colon);
            port_text = hostport.substr(colon + 1);
        }
        else out.host = hostport;
    }
    if (out.host.empty()) { err = "the URL has no host"; return false; }
    out.port = def_port;
    if (!port_text.empty())
    {
        long p = 0;
        for (char c : port_text)
        {
            if (c < '0' || c > '9') { err = "bad port in the URL"; return false; }
            p = p * 10 + (c - '0');
            if (p > 65535) break;
        }
        if (p <= 0 || p > 65535) { err = "the port must be 1..65535"; return false; }
        out.port = (int)p;
    }
    if (out.websocket)
    {
        if (out.path.empty()) out.path = "/mqtt";
    }
    else if (!out.path.empty() && out.path != "/") { err = "mqtt:// and mqtts:// URLs have no path"; return false; }
    return true;
}

// ============================================================
// Waker
// ============================================================

Waker::Waker() : sock_(NO_SOCKET)
{
    sock_t s = ::socket(AF_INET, SOCK_DGRAM, 0);
    if ((std::intptr_t)s == NO_SOCKET) return;
    sockaddr_in a;
    std::memset(&a, 0, sizeof(a));
    a.sin_family = AF_INET;
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    a.sin_port = 0;
    socklen_t len = sizeof(a);
    if (::bind(s, (sockaddr*)&a, sizeof(a)) != 0 || ::getsockname(s, (sockaddr*)&a, &len) != 0 ||
        ::connect(s, (sockaddr*)&a, sizeof(a)) != 0 || !set_nonblocking((std::intptr_t)s))
    {
        close_socket((std::intptr_t)s);
        return;
    }
    sock_ = (std::intptr_t)s;
}

Waker::~Waker() { close_socket(sock_); }
bool Waker::ok() const { return sock_ != NO_SOCKET; }

void Waker::wake()
{
    if (sock_ == NO_SOCKET) return;
    char b = 1;
    (void)::send((sock_t)sock_, &b, 1, 0);
}

void Waker::drain()
{
    if (sock_ == NO_SOCKET) return;
    char buf[64];
    for (int i = 0; i < 64; ++i)
        if (::recv((sock_t)sock_, buf, sizeof(buf), 0) <= 0) break;
}

// ============================================================
// Transport
// ============================================================

struct Transport::Tls
{
    mbedtls_ssl_context ssl;
    mbedtls_ssl_config conf;
    mbedtls_x509_crt ca;
    mbedtls_x509_crt cert;
    mbedtls_pk_context key;
    bool apple_trust = false;    // check the broker's chain with Security.framework after the hand-shake
    std::size_t pending_write = 0;  // length of an ssl_write that returned WANT_WRITE (must be repeated as is)

    Tls()
    {
        mbedtls_ssl_init(&ssl);
        mbedtls_ssl_config_init(&conf);
        mbedtls_x509_crt_init(&ca);
        mbedtls_x509_crt_init(&cert);
        mbedtls_pk_init(&key);
    }
    ~Tls()
    {
        mbedtls_ssl_free(&ssl);
        mbedtls_ssl_config_free(&conf);
        mbedtls_x509_crt_free(&ca);
        mbedtls_x509_crt_free(&cert);
        mbedtls_pk_free(&key);
    }
};

namespace
{
int bio_send(void* ctx, const unsigned char* buf, size_t len)
{
    std::intptr_t s = *(std::intptr_t*)ctx;
    int n = (int)::send((sock_t)s, (const char*)buf, (int)std::min<size_t>(len, 1 << 20), SEND_FLAGS);
    if (n >= 0) return n;
    int e = last_sock_error();
    if (would_block(e)) return MBEDTLS_ERR_SSL_WANT_WRITE;
    return -0x004E;  // MBEDTLS_ERR_NET_SEND_FAILED
}

int bio_recv(void* ctx, unsigned char* buf, size_t len)
{
    std::intptr_t s = *(std::intptr_t*)ctx;
    int n = (int)::recv((sock_t)s, (char*)buf, (int)std::min<size_t>(len, 1 << 20), 0);
    if (n >= 0) return n;  // 0 = EOF
    int e = last_sock_error();
    if (would_block(e)) return MBEDTLS_ERR_SSL_WANT_READ;
    return -0x004C;  // MBEDTLS_ERR_NET_RECV_FAILED
}
}  // namespace

Transport::Transport() : sock_(NO_SOCKET) {}
Transport::~Transport() { close(); }

void Transport::close()
{
    if (tls_ && phase_ == Phase::Open) (void)mbedtls_ssl_close_notify(&tls_->ssl);
    close_socket(sock_);
    sock_ = NO_SOCKET;
    tls_.reset();
    phase_ = Phase::Closed;
    out_.clear();
    out_pos_ = 0;
    ws_in_.clear();
    ws_msg_.clear();
    ws_key_.clear();
    want_read_ = want_write_ = false;
}

Transport::Result Transport::start(const Url& url, const TlsOptions& tls)
{
    close();
    error_.clear();
    ws_close_code_ = 0;
    url_ = url;
    tls_opts_ = tls;
    addrs_.clear();
    addr_index_ = 0;

    addrinfo hints;
    std::memset(&hints, 0, sizeof(hints));
    hints.ai_family = AF_UNSPEC;
    hints.ai_socktype = SOCK_STREAM;
    hints.ai_protocol = IPPROTO_TCP;
    addrinfo* res = nullptr;
    std::string port = std::to_string(url.port);
    int r = getaddrinfo(url.host.c_str(), port.c_str(), &hints, &res);
    if (r != 0 || !res)
    {
#ifdef _WIN32
        error_ = "could not resolve '" + url.host + "' (" + sock_error_text(r) + ")";
#else
        error_ = "could not resolve '" + url.host + "' (" + std::string(gai_strerror(r)) + ")";
#endif
        return Failed;
    }
    for (addrinfo* a = res; a; a = a->ai_next)
    {
        const std::uint8_t* p = (const std::uint8_t*)a->ai_addr;
        addrs_.emplace_back(p, p + a->ai_addrlen);
    }
    freeaddrinfo(res);

    if (url.tls)
    {
        tls_ = std::make_unique<Tls>();
        Tls& t = *tls_;
        int rc = mbedtls_ssl_config_defaults(&t.conf, MBEDTLS_SSL_IS_CLIENT, MBEDTLS_SSL_TRANSPORT_STREAM, MBEDTLS_SSL_PRESET_DEFAULT);
        if (rc != 0) { error_ = "TLS set-up: " + tls_error_text(rc); return Failed; }
        mbedtls_ssl_conf_rng(&t.conf, mbedtls_ctr_drbg_random, &g_drbg);
        if (!tls.verify)
        {
            mbedtls_ssl_conf_authmode(&t.conf, MBEDTLS_SSL_VERIFY_NONE);
        }
        else if (!tls.ca_pem.empty())
        {
            rc = mbedtls_x509_crt_parse(&t.ca, (const unsigned char*)tls.ca_pem.c_str(), tls.ca_pem.size() + 1);
            if (rc < 0) { error_ = "tls_ca_pem / tls_ca_file: " + tls_error_text(rc); return Failed; }
            mbedtls_ssl_conf_ca_chain(&t.conf, &t.ca, nullptr);
            mbedtls_ssl_conf_authmode(&t.conf, MBEDTLS_SSL_VERIFY_REQUIRED);
        }
        else
        {
#ifdef __APPLE__
            // The hand-shake records the broker's chain; Security.framework checks it against the system's trust
            // settings afterwards (verify_apple_trust)
            t.apple_trust = true;
            mbedtls_ssl_conf_authmode(&t.conf, MBEDTLS_SSL_VERIFY_OPTIONAL);
#else
            if (load_system_roots() <= 0)
            {
                error_ = "no trusted root certificates found on this system: give MqttOptions.tls_ca_pem or tls_ca_file";
                return Failed;
            }
            mbedtls_ssl_conf_ca_chain(&t.conf, &g_roots, nullptr);
            mbedtls_ssl_conf_authmode(&t.conf, MBEDTLS_SSL_VERIFY_REQUIRED);
#endif
        }
        if (!tls.cert_pem.empty() || !tls.key_pem.empty())
        {
            if (tls.cert_pem.empty() || tls.key_pem.empty()) { error_ = "a client certificate needs both tls_cert_pem and tls_key_pem"; return Failed; }
            rc = mbedtls_x509_crt_parse(&t.cert, (const unsigned char*)tls.cert_pem.c_str(), tls.cert_pem.size() + 1);
            if (rc != 0) { error_ = "tls_cert_pem: " + tls_error_text(rc); return Failed; }
            rc = mbedtls_pk_parse_key(&t.key, (const unsigned char*)tls.key_pem.c_str(), tls.key_pem.size() + 1,
                                      tls.key_password.empty() ? nullptr : (const unsigned char*)tls.key_password.data(),
                                      tls.key_password.size(), mbedtls_ctr_drbg_random, &g_drbg);
            if (rc != 0) { error_ = "tls_key_pem: " + tls_error_text(rc); return Failed; }
            rc = mbedtls_ssl_conf_own_cert(&t.conf, &t.cert, &t.key);
            if (rc != 0) { error_ = "client certificate: " + tls_error_text(rc); return Failed; }
        }
        rc = mbedtls_ssl_setup(&t.ssl, &t.conf);
        if (rc != 0) { error_ = "TLS set-up: " + tls_error_text(rc); return Failed; }
        const std::string& name = tls.server_name.empty() ? url.host : tls.server_name;
        rc = mbedtls_ssl_set_hostname(&t.ssl, name.c_str());
        if (rc != 0) { error_ = "TLS host name: " + tls_error_text(rc); return Failed; }
        mbedtls_ssl_set_bio(&t.ssl, &sock_, bio_send, bio_recv, nullptr);
    }

    phase_ = Phase::Idle;
    if (!next_address()) return Failed;
    return Pending;
}

bool Transport::next_address()
{
    std::string last_err;
    while (addr_index_ < addrs_.size())
    {
        const auto& blob = addrs_[addr_index_++];
        const sockaddr* sa = (const sockaddr*)blob.data();
        close_socket(sock_);
        sock_ = NO_SOCKET;
        sock_t s = ::socket(sa->sa_family, SOCK_STREAM, IPPROTO_TCP);
        if ((std::intptr_t)s == NO_SOCKET) { last_err = sock_error_text(last_sock_error()); continue; }
        sock_ = (std::intptr_t)s;
        set_nonblocking(sock_);
        int one = 1;
        setsockopt(s, IPPROTO_TCP, TCP_NODELAY, (const char*)&one, sizeof(one));
#ifdef SO_NOSIGPIPE
        setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, (const char*)&one, sizeof(one));
#endif
        int r = ::connect(s, sa, (socklen_t)blob.size());
        if (r == 0 || would_block(last_sock_error()))
        {
            phase_ = Phase::TcpConnecting;
            want_read_ = false;
            want_write_ = true;
            return true;
        }
        last_err = sock_error_text(last_sock_error());
    }
    close_socket(sock_);
    sock_ = NO_SOCKET;
    error_ = last_err.empty() ? "could not connect" : last_err;
    return false;
}

Transport::Result Transport::step_connect()
{
    for (int guard = 0; guard < 8; ++guard)
    {
        Result r;
        switch (phase_)
        {
        case Phase::TcpConnecting: r = tcp_step(); break;
        case Phase::TlsHandshake: r = tls_step(); break;
        case Phase::WsHandshake: r = ws_step(); break;
        case Phase::Open: return Done;
        default: if (error_.empty()) error_ = "not connecting"; return Failed;
        }
        if (r != Done) return r;
        // The step finished: go on with the next phase in the same call
    }
    return Pending;
}

Transport::Result Transport::tcp_step()
{
    int w = wait_sockets(sock_, false, true, NO_SOCKET, 0);
    if (!(w & (WAIT_WRITE | WAIT_ERROR))) return Pending;
    int err = 0;
    socklen_t len = sizeof(err);
    getsockopt((sock_t)sock_, SOL_SOCKET, SO_ERROR, (char*)&err, &len);
    if (err != 0 || ((w & WAIT_ERROR) && !(w & WAIT_WRITE)))
    {
        error_ = sock_error_text(err ? err : last_sock_error());
        std::string keep = error_;
        if (next_address()) return Pending;
        error_ = keep;
        return Failed;
    }
    if (tls_) { phase_ = Phase::TlsHandshake; return Done; }
    if (url_.websocket) { phase_ = Phase::WsHandshake; return Done; }
    phase_ = Phase::Open;
    want_write_ = false;
    want_read_ = true;
    return Done;
}

Transport::Result Transport::tls_step()
{
    int r = mbedtls_ssl_handshake(&tls_->ssl);
    if (r == MBEDTLS_ERR_SSL_WANT_READ) { want_read_ = true; want_write_ = false; return Pending; }
    if (r == MBEDTLS_ERR_SSL_WANT_WRITE) { want_read_ = false; want_write_ = true; return Pending; }
    if (r != 0)
    {
        if (r == MBEDTLS_ERR_X509_CERT_VERIFY_FAILED)
        {
            char info[512] = { 0 };
            mbedtls_x509_crt_verify_info(info, sizeof(info), "", mbedtls_ssl_get_verify_result(&tls_->ssl));
            std::string s(info);
            for (auto& c : s) if (c == '\n') c = ';';
            while (!s.empty() && (s.back() == ';' || s.back() == ' ')) s.pop_back();
            error_ = "the broker's certificate was not accepted: " + s;
        }
        else error_ = "TLS hand-shake failed: " + tls_error_text(r);
        return Failed;
    }
    if (tls_->apple_trust && !verify_apple_trust()) return Failed;
    if (url_.websocket) { phase_ = Phase::WsHandshake; return Done; }
    phase_ = Phase::Open;
    want_write_ = false;
    want_read_ = true;
    return Done;
}

#ifdef __APPLE__
bool Transport::verify_apple_trust()
{
    const mbedtls_x509_crt* peer = mbedtls_ssl_get_peer_cert(&tls_->ssl);
    if (!peer) { error_ = "the broker sent no certificate"; return false; }
    CFMutableArrayRef certs = CFArrayCreateMutable(nullptr, 0, &kCFTypeArrayCallBacks);
    for (const mbedtls_x509_crt* c = peer; c && c->raw.len; c = c->next)
    {
        CFDataRef d = CFDataCreate(nullptr, c->raw.p, (CFIndex)c->raw.len);
        SecCertificateRef sc = d ? SecCertificateCreateWithData(nullptr, d) : nullptr;
        if (d) CFRelease(d);
        if (sc) { CFArrayAppendValue(certs, sc); CFRelease(sc); }
    }
    const std::string& name = tls_opts_.server_name.empty() ? url_.host : tls_opts_.server_name;
    CFStringRef host = CFStringCreateWithCString(nullptr, name.c_str(), kCFStringEncodingUTF8);
    SecPolicyRef policy = SecPolicyCreateSSL(true, host);
    SecTrustRef trust = nullptr;
    bool ok = false;
    std::string why = "could not check it";
    if (SecTrustCreateWithCertificates(certs, policy, &trust) == errSecSuccess && trust)
    {
        CFErrorRef cferr = nullptr;
        ok = SecTrustEvaluateWithError(trust, &cferr);
        if (!ok && cferr)
        {
            CFStringRef desc = CFErrorCopyDescription(cferr);
            char buf[512] = { 0 };
            if (desc && CFStringGetCString(desc, buf, sizeof(buf), kCFStringEncodingUTF8)) why = buf;
            if (desc) CFRelease(desc);
        }
        if (cferr) CFRelease(cferr);
        CFRelease(trust);
    }
    if (policy) CFRelease(policy);
    if (host) CFRelease(host);
    CFRelease(certs);
    if (!ok) error_ = "the broker's certificate was not accepted: " + why;
    return ok;
}
#else
bool Transport::verify_apple_trust() { return true; }
#endif

Transport::Result Transport::ws_step()
{
    if (ws_key_.empty())
    {
        unsigned char nonce[16];
        random_bytes(nonce, sizeof(nonce));
        unsigned char b64[64];
        size_t olen = 0;
        mbedtls_base64_encode(b64, sizeof(b64), &olen, nonce, sizeof(nonce));
        ws_key_.assign((const char*)b64, olen);
        bool ipv6 = url_.host.find(':') != std::string::npos;
        std::string host = ipv6 ? "[" + url_.host + "]" : url_.host;
        bool default_port = (url_.tls && url_.port == 443) || (!url_.tls && url_.port == 80);
        std::ostringstream req;
        req << "GET " << url_.path << " HTTP/1.1\r\n"
            << "Host: " << host << (default_port ? "" : ":" + std::to_string(url_.port)) << "\r\n"
            << "Upgrade: websocket\r\n"
            << "Connection: Upgrade\r\n"
            << "Sec-WebSocket-Key: " << ws_key_ << "\r\n"
            << "Sec-WebSocket-Version: 13\r\n"
            << "Sec-WebSocket-Protocol: mqtt\r\n"
            << "User-Agent: GMMQTT\r\n\r\n";
        std::string s = req.str();
        out_.insert(out_.end(), s.begin(), s.end());
    }
    if (!flush()) return Failed;
    if (has_pending_output()) { want_write_ = true; want_read_ = false; return Pending; }
    // Read the HTTP answer
    std::uint8_t buf[4096];
    for (;;)
    {
        int n = raw_read(buf, sizeof(buf));
        if (n < 0) { if (error_.empty()) error_ = "the broker closed the connection during the WebSocket hand-shake"; return Failed; }
        if (n == 0) break;
        ws_in_.insert(ws_in_.end(), buf, buf + n);
        if (ws_in_.size() > 16384) { error_ = "WebSocket hand-shake: the answer is too long"; return Failed; }
    }
    static const char END[] = "\r\n\r\n";
    auto it = std::search(ws_in_.begin(), ws_in_.end(), END, END + 4);
    if (it == ws_in_.end()) { want_read_ = true; want_write_ = false; return Pending; }
    std::string head(ws_in_.begin(), it);
    ws_in_.erase(ws_in_.begin(), it + 4);  // anything after the headers is already WebSocket data

    std::istringstream lines(head);
    std::string status;
    std::getline(lines, status);
    if (!status.empty() && status.back() == '\r') status.pop_back();
    if (status.size() < 12 || status.compare(0, 5, "HTTP/") != 0 || status.find(" 101") == std::string::npos)
    {
        error_ = "WebSocket hand-shake refused: " + (status.empty() ? std::string("no answer") : status);
        return Failed;
    }
    std::string accept, protocol;
    std::string line;
    while (std::getline(lines, line))
    {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        std::size_t colon = line.find(':');
        if (colon == std::string::npos) continue;
        std::string value = line.substr(colon + 1);
        while (!value.empty() && value.front() == ' ') value.erase(value.begin());
        if (iequals_prefix(line, "sec-websocket-accept:")) accept = value;
        else if (iequals_prefix(line, "sec-websocket-protocol:")) protocol = value;
    }
    std::string material = ws_key_ + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
    unsigned char sha[20];
    mbedtls_sha1((const unsigned char*)material.data(), material.size(), sha);
    unsigned char b64[64];
    size_t olen = 0;
    mbedtls_base64_encode(b64, sizeof(b64), &olen, sha, sizeof(sha));
    if (accept != std::string((const char*)b64, olen)) { error_ = "WebSocket hand-shake: wrong Sec-WebSocket-Accept"; return Failed; }
    if (!protocol.empty() && protocol != "mqtt") { error_ = "WebSocket hand-shake: the broker chose protocol '" + protocol + "'"; return Failed; }
    phase_ = Phase::Open;
    want_read_ = true;
    want_write_ = false;
    return Done;
}

bool Transport::raw_write(const std::uint8_t* p, std::size_t n, std::size_t& written)
{
    written = 0;
    if (tls_)
    {
        std::size_t len = tls_->pending_write ? tls_->pending_write : std::min<std::size_t>(n, 16384);
        int r = mbedtls_ssl_write(&tls_->ssl, p, len);
        if (r == MBEDTLS_ERR_SSL_WANT_WRITE || r == MBEDTLS_ERR_SSL_WANT_READ)
        {
            tls_->pending_write = len;
            want_write_ = true;
            return true;
        }
        tls_->pending_write = 0;
        if (r < 0) { error_ = "TLS write failed: " + tls_error_text(r); return false; }
        written = (std::size_t)r;
        return true;
    }
    int r = (int)::send((sock_t)sock_, (const char*)p, (int)std::min<std::size_t>(n, 1 << 20), SEND_FLAGS);
    if (r >= 0) { written = (std::size_t)r; return true; }
    int e = last_sock_error();
    if (would_block(e)) { want_write_ = true; return true; }
    error_ = sock_error_text(e);
    return false;
}

int Transport::raw_read(std::uint8_t* p, std::size_t n)
{
    if (tls_)
    {
        for (int guard = 0; guard < 16; ++guard)
        {
            int r = mbedtls_ssl_read(&tls_->ssl, p, n);
            if (r > 0) return r;
            if (r == MBEDTLS_ERR_SSL_WANT_READ) return 0;
            if (r == MBEDTLS_ERR_SSL_WANT_WRITE) { want_write_ = true; return 0; }
            if (r == MBEDTLS_ERR_SSL_RECEIVED_NEW_SESSION_TICKET) continue;  // TLS 1.3: not data, read again
            if (r == 0 || r == MBEDTLS_ERR_SSL_PEER_CLOSE_NOTIFY) { error_ = "the broker closed the connection"; return -1; }
            error_ = "TLS read failed: " + tls_error_text(r);
            return -1;
        }
        return 0;
    }
    int r = (int)::recv((sock_t)sock_, (char*)p, (int)std::min<std::size_t>(n, 1 << 20), 0);
    if (r > 0) return r;
    if (r == 0) { error_ = "the broker closed the connection"; return -1; }
    int e = last_sock_error();
    if (would_block(e)) return 0;
    error_ = sock_error_text(e);
    return -1;
}

void Transport::queue_ws_frame(int opcode, const std::uint8_t* p, std::size_t n)
{
    std::uint8_t hdr[14];
    std::size_t h = 0;
    hdr[h++] = (std::uint8_t)(0x80 | opcode);
    if (n < 126) hdr[h++] = (std::uint8_t)(0x80 | n);
    else if (n < 65536) { hdr[h++] = 0x80 | 126; hdr[h++] = (std::uint8_t)(n >> 8); hdr[h++] = (std::uint8_t)n; }
    else
    {
        hdr[h++] = 0x80 | 127;
        for (int i = 7; i >= 0; --i) hdr[h++] = (std::uint8_t)((std::uint64_t)n >> (i * 8));
    }
    std::uint8_t mask[4];
    random_bytes(mask, 4);
    std::memcpy(hdr + h, mask, 4);
    h += 4;
    std::size_t at = out_.size();
    out_.resize(at + h + n);
    std::memcpy(out_.data() + at, hdr, h);
    for (std::size_t i = 0; i < n; ++i) out_[at + h + i] = (std::uint8_t)(p[i] ^ mask[i & 3]);
}

bool Transport::send(const std::vector<std::uint8_t>& bytes)
{
    if (phase_ != Phase::Open) return false;
    if (url_.websocket) queue_ws_frame(2, bytes.data(), bytes.size());
    else out_.insert(out_.end(), bytes.begin(), bytes.end());
    return flush();
}

bool Transport::flush()
{
    want_write_ = false;
    while (out_pos_ < out_.size())
    {
        std::size_t w = 0;
        if (!raw_write(out_.data() + out_pos_, out_.size() - out_pos_, w)) return false;
        if (w == 0) { want_write_ = true; break; }
        out_pos_ += w;
    }
    if (out_pos_ >= out_.size())
    {
        out_.clear();
        out_pos_ = 0;
    }
    else if (out_pos_ > 65536)
    {
        out_.erase(out_.begin(), out_.begin() + (std::ptrdiff_t)out_pos_);
        out_pos_ = 0;
    }
    return true;
}

bool Transport::has_pending_output() const { return out_pos_ < out_.size(); }

bool Transport::process_ws_input(std::vector<std::uint8_t>& out)
{
    std::size_t pos = 0;
    bool alive = true;
    while (alive)
    {
        std::size_t avail = ws_in_.size() - pos;
        if (avail < 2) break;
        const std::uint8_t* p = ws_in_.data() + pos;
        int opcode = p[0] & 0x0F;
        bool masked = (p[1] & 0x80) != 0;
        std::uint64_t len = p[1] & 0x7F;
        std::size_t h = 2;
        if (len == 126)
        {
            if (avail < 4) break;
            len = ((std::uint64_t)p[2] << 8) | p[3];
            h = 4;
        }
        else if (len == 127)
        {
            if (avail < 10) break;
            len = 0;
            for (int i = 0; i < 8; ++i) len = (len << 8) | p[2 + i];
            h = 10;
        }
        if (len > (300ull << 20)) { error_ = "WebSocket frame too large"; return false; }
        std::size_t mh = masked ? 4 : 0;
        if (avail < h + mh + len) break;
        const std::uint8_t* mask = p + h;
        const std::uint8_t* data = p + h + mh;
        std::vector<std::uint8_t> payload(data, data + (std::size_t)len);
        if (masked)
            for (std::size_t i = 0; i < payload.size(); ++i) payload[i] ^= mask[i & 3];
        pos += h + mh + (std::size_t)len;
        switch (opcode)
        {
        case 0x0: case 0x1: case 0x2:
            out.insert(out.end(), payload.begin(), payload.end());  // MQTT is a byte stream: frame edges don't matter
            break;
        case 0x8:
            ws_close_code_ = payload.size() >= 2 ? ((payload[0] << 8) | payload[1]) : 1005;
            error_ = "the broker closed the WebSocket (code " + std::to_string(ws_close_code_) + ")";
            if (payload.size() > 2) error_ += ": " + std::string(payload.begin() + 2, payload.end());
            queue_ws_frame(0x8, payload.data(), std::min<std::size_t>(payload.size(), 2));
            (void)flush();
            alive = false;
            break;
        case 0x9:
            queue_ws_frame(0xA, payload.data(), payload.size());
            break;
        default:
            break;  // pong and reserved opcodes
        }
    }
    ws_in_.erase(ws_in_.begin(), ws_in_.begin() + (std::ptrdiff_t)pos);
    return alive;
}

bool Transport::receive(std::vector<std::uint8_t>& out)
{
    if (phase_ != Phase::Open) return false;
    std::uint8_t buf[16384];
    bool ok = true;
    for (int i = 0; i < 64; ++i)  // at most 1 MB per call, then let the loop breathe
    {
        int n = raw_read(buf, sizeof(buf));
        if (n < 0) { ok = false; break; }
        if (n == 0) break;
        if (url_.websocket) ws_in_.insert(ws_in_.end(), buf, buf + n);
        else out.insert(out.end(), buf, buf + n);
    }
    if (url_.websocket && !ws_in_.empty())
    {
        if (!process_ws_input(out)) return false;
        if (has_pending_output() && !flush()) return false;
    }
    return ok;
}

bool Transport::wants_read() const { return phase_ == Phase::Open || want_read_; }
bool Transport::wants_write() const { return has_pending_output() || want_write_; }

}  // namespace mqtt
