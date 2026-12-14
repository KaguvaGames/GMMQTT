// GMMQTT: MQTT 3.1.1 / 5.0 packet encoding and decoding (no I/O). Used by GMMQTT_native.cpp.
#pragma once

#include <cstddef>
#include <cstdint>
#include <optional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace mqtt
{

enum PacketType : std::uint8_t
{
    CONNECT = 1, CONNACK = 2, PUBLISH = 3, PUBACK = 4, PUBREC = 5, PUBREL = 6, PUBCOMP = 7, SUBSCRIBE = 8,
    SUBACK = 9, UNSUBSCRIBE = 10, UNSUBACK = 11, PINGREQ = 12, PINGRESP = 13, DISCONNECT = 14, AUTH = 15
};

constexpr std::uint32_t MAX_REMAINING_LENGTH = 268435455u;

// MQTT 5 properties (only the ones present are set)
struct Properties
{
    std::optional<std::uint8_t> payload_format;            // 0x01
    std::optional<std::uint32_t> message_expiry;           // 0x02
    std::optional<std::string> content_type;               // 0x03
    std::optional<std::string> response_topic;             // 0x08
    std::optional<std::string> correlation_data;           // 0x09
    std::vector<std::uint32_t> subscription_ids;           // 0x0B (several in PUBLISH)
    std::optional<std::uint32_t> session_expiry;           // 0x11
    std::optional<std::string> assigned_client_id;         // 0x12
    std::optional<std::uint16_t> server_keep_alive;        // 0x13
    std::optional<std::string> auth_method;                // 0x15
    std::optional<std::string> auth_data;                  // 0x16
    std::optional<std::uint8_t> request_problem_info;      // 0x17
    std::optional<std::uint32_t> will_delay;               // 0x18
    std::optional<std::uint8_t> request_response_info;     // 0x19
    std::optional<std::string> response_info;              // 0x1A
    std::optional<std::string> server_reference;           // 0x1C
    std::optional<std::string> reason_string;              // 0x1F
    std::optional<std::uint16_t> receive_maximum;          // 0x21
    std::optional<std::uint16_t> topic_alias_maximum;      // 0x22
    std::optional<std::uint16_t> topic_alias;              // 0x23
    std::optional<std::uint8_t> maximum_qos;               // 0x24
    std::optional<std::uint8_t> retain_available;          // 0x25
    std::vector<std::pair<std::string, std::string>> user; // 0x26
    std::optional<std::uint32_t> maximum_packet_size;      // 0x27
    std::optional<std::uint8_t> wildcard_available;        // 0x28
    std::optional<std::uint8_t> sub_ids_available;         // 0x29
    std::optional<std::uint8_t> shared_available;          // 0x2A
};

// Byte writer (big-endian, as MQTT)
class Writer
{
public:
    std::vector<std::uint8_t> bytes;

    void u8(std::uint8_t v) { bytes.push_back(v); }
    void u16(std::uint16_t v) { bytes.push_back((std::uint8_t)(v >> 8)); bytes.push_back((std::uint8_t)v); }
    void u32(std::uint32_t v) { u16((std::uint16_t)(v >> 16)); u16((std::uint16_t)v); }
    void varint(std::uint32_t v);
    void str(std::string_view s) { u16((std::uint16_t)s.size()); raw(s.data(), s.size()); }  // UTF-8 string / binary data
    void raw(const void* p, std::size_t n) { const auto* b = (const std::uint8_t*)p; bytes.insert(bytes.end(), b, b + n); }
    void properties(const Properties& p);  // property length + properties
};

// Byte reader over one packet's body; every read sets `ok` false instead of reading past the end
class Reader
{
public:
    Reader(const std::uint8_t* p, std::size_t n) : p_(p), n_(n) {}
    bool ok = true;
    std::size_t left() const { return n_ - pos_; }
    std::uint8_t u8();
    std::uint16_t u16();
    std::uint32_t u32();
    std::uint32_t varint();
    std::string str();
    bool properties(Properties& out);  // property length + properties
    const std::uint8_t* here() const { return p_ + pos_; }
    void skip(std::size_t n) { if (n > left()) { ok = false; pos_ = n_; } else pos_ += n; }

private:
    const std::uint8_t* p_;
    std::size_t n_;
    std::size_t pos_ = 0;
};

// A whole packet: fixed header byte + remaining length + body
std::vector<std::uint8_t> frame(std::uint8_t header, const std::vector<std::uint8_t>& body);

// Looks for one complete packet at the start of `data`. Returns its total size (0 = need more bytes, -1 = malformed
// remaining length), and the header byte / body offset / body size.
long long split(const std::uint8_t* data, std::size_t n, std::uint8_t& header, std::size_t& body_offset, std::size_t& body_size);

// Text helpers
bool valid_utf8(const std::uint8_t* p, std::size_t n, bool allow_nul);
bool valid_topic_name(std::string_view topic, std::string& err);     // for PUBLISH
bool valid_topic_filter(std::string_view filter, std::string& err);  // for SUBSCRIBE / UNSUBSCRIBE
bool topic_matches(std::string_view filter, std::string_view topic);

// Names of reason codes (MQTT 5) and CONNACK return codes (3.1.1)
const char* reason_name(int code);
const char* connack_v311_name(int code);

}  // namespace mqtt
