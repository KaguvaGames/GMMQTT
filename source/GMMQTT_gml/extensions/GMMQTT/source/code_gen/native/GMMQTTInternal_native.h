// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class MqttResult : std::int64_t
    {
        Ok = 0,
        InvalidClient = -1,
        InvalidArgument = -2,
        NotConnected = -3,
        QueueFull = -4,
        Unsupported = -5,
        TooLarge = -6,
        Failed = -7,
        Cancelled = -8,
        Timeout = -9
    };

    enum class MqttState : std::int64_t
    {
        Disconnected = 0,
        Connecting = 1,
        Connected = 2,
        WaitingToReconnect = 3,
        Disconnecting = 4
    };

    enum class MqttVersion : std::int64_t
    {
        V311 = 4,
        V5 = 5
    };

    enum class MqttRetainHandling : std::int64_t
    {
        SendOnSubscribe = 0,
        SendIfNew = 1,
        DontSend = 2
    };

}


namespace gm_structs
{
    struct MqttOptions;
    struct MqttPublishOptions;
    struct MqttSubscribeOptions;
    struct MqttStatus;
    struct MqttMessage;
    struct MqttPublishResult;
    struct MqttSubscribeResult;

    struct MqttOptions
    {
        std::optional<std::string> client_id;
        std::optional<gm_enums::MqttVersion> version;
        std::optional<bool> clean_start;
        std::optional<std::int32_t> keep_alive;
        std::optional<double> session_expiry;
        std::optional<std::string> username;
        std::optional<std::string> password;
        std::optional<std::int32_t> connect_timeout_ms;
        std::optional<bool> auto_reconnect;
        std::optional<std::int32_t> reconnect_min_ms;
        std::optional<std::int32_t> reconnect_max_ms;
        std::optional<bool> resubscribe;
        std::optional<std::int32_t> max_queued;
        std::optional<std::string> will_topic;
        std::optional<std::string> will_payload;
        std::optional<std::int32_t> will_qos;
        std::optional<bool> will_retain;
        std::optional<double> will_delay;
        std::optional<double> will_message_expiry;
        std::optional<std::vector<std::string>> user_properties;
        std::optional<std::int32_t> receive_maximum;
        std::optional<double> maximum_packet_size;
        std::optional<std::int32_t> topic_alias_maximum;
        std::optional<bool> tls_verify;
        std::optional<std::string> tls_ca_pem;
        std::optional<std::string> tls_ca_file;
        std::optional<std::string> tls_cert_pem;
        std::optional<std::string> tls_key_pem;
        std::optional<std::string> tls_key_password;
        std::optional<std::string> tls_server_name;
    };

    struct MqttPublishOptions
    {
        std::optional<std::int32_t> qos;
        std::optional<bool> retain;
        std::optional<double> message_expiry;
        std::optional<std::string> content_type;
        std::optional<std::string> response_topic;
        std::optional<std::string> correlation_data;
        std::optional<bool> payload_is_utf8;
        std::optional<std::vector<std::string>> user_properties;
    };

    struct MqttSubscribeOptions
    {
        std::optional<std::int32_t> qos;
        std::optional<bool> no_local;
        std::optional<bool> retain_as_published;
        std::optional<gm_enums::MqttRetainHandling> retain_handling;
        std::optional<double> subscription_id;
    };

    struct MqttStatus
    {
        std::int32_t client;
        std::int32_t state;
        bool session_present;
        std::int32_t reason_code;
        std::string error;
        std::int32_t reconnect_ms;
        std::int32_t attempt;
        std::int32_t version;
        std::string assigned_client_id;
        std::int32_t server_keep_alive;
        std::int32_t maximum_qos;
        bool retain_available;
        double maximum_packet_size;
        std::int32_t receive_maximum;
        std::string reason_string;
    };

    struct MqttMessage
    {
        std::int32_t client;
        std::string topic;
        std::string text;
        std::int32_t payload;
        std::int32_t size;
        std::int32_t qos;
        bool retain;
        bool dup;
        std::string content_type;
        std::string response_topic;
        std::string correlation_data;
        std::int32_t payload_format;
        double message_expiry;
        std::vector<double> subscription_ids;
        std::vector<std::string> user_properties;
    };

    struct MqttPublishResult
    {
        std::int32_t client;
        std::int32_t request;
        bool ok;
        std::int32_t result;
        std::int32_t reason_code;
        std::string error;
    };

    struct MqttSubscribeResult
    {
        std::int32_t client;
        std::int32_t request;
        bool ok;
        std::int32_t result;
        std::vector<double> reason_codes;
        std::string error;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::MqttOptions>(gm::byteio::IByteWriter& _buf, const gm_structs::MqttOptions& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.client_id);
        gm::wire::codec::writeValue(_buf, obj.version);
        gm::wire::codec::writeValue(_buf, obj.clean_start);
        gm::wire::codec::writeValue(_buf, obj.keep_alive);
        gm::wire::codec::writeValue(_buf, obj.session_expiry);
        gm::wire::codec::writeValue(_buf, obj.username);
        gm::wire::codec::writeValue(_buf, obj.password);
        gm::wire::codec::writeValue(_buf, obj.connect_timeout_ms);
        gm::wire::codec::writeValue(_buf, obj.auto_reconnect);
        gm::wire::codec::writeValue(_buf, obj.reconnect_min_ms);
        gm::wire::codec::writeValue(_buf, obj.reconnect_max_ms);
        gm::wire::codec::writeValue(_buf, obj.resubscribe);
        gm::wire::codec::writeValue(_buf, obj.max_queued);
        gm::wire::codec::writeValue(_buf, obj.will_topic);
        gm::wire::codec::writeValue(_buf, obj.will_payload);
        gm::wire::codec::writeValue(_buf, obj.will_qos);
        gm::wire::codec::writeValue(_buf, obj.will_retain);
        gm::wire::codec::writeValue(_buf, obj.will_delay);
        gm::wire::codec::writeValue(_buf, obj.will_message_expiry);
        gm::wire::codec::writeValue(_buf, obj.user_properties);
        gm::wire::codec::writeValue(_buf, obj.receive_maximum);
        gm::wire::codec::writeValue(_buf, obj.maximum_packet_size);
        gm::wire::codec::writeValue(_buf, obj.topic_alias_maximum);
        gm::wire::codec::writeValue(_buf, obj.tls_verify);
        gm::wire::codec::writeValue(_buf, obj.tls_ca_pem);
        gm::wire::codec::writeValue(_buf, obj.tls_ca_file);
        gm::wire::codec::writeValue(_buf, obj.tls_cert_pem);
        gm::wire::codec::writeValue(_buf, obj.tls_key_pem);
        gm::wire::codec::writeValue(_buf, obj.tls_key_password);
        gm::wire::codec::writeValue(_buf, obj.tls_server_name);
    }

    template<>
    inline gm_structs::MqttOptions readValue<gm_structs::MqttOptions>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MqttOptions obj;
        obj.client_id = gm::wire::codec::readOptional<std::string>(_buf);
        obj.version = gm::wire::codec::readOptional<gm_enums::MqttVersion>(_buf);
        obj.clean_start = gm::wire::codec::readOptional<bool>(_buf);
        obj.keep_alive = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.session_expiry = gm::wire::codec::readOptional<double>(_buf);
        obj.username = gm::wire::codec::readOptional<std::string>(_buf);
        obj.password = gm::wire::codec::readOptional<std::string>(_buf);
        obj.connect_timeout_ms = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.auto_reconnect = gm::wire::codec::readOptional<bool>(_buf);
        obj.reconnect_min_ms = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.reconnect_max_ms = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.resubscribe = gm::wire::codec::readOptional<bool>(_buf);
        obj.max_queued = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.will_topic = gm::wire::codec::readOptional<std::string>(_buf);
        obj.will_payload = gm::wire::codec::readOptional<std::string>(_buf);
        obj.will_qos = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.will_retain = gm::wire::codec::readOptional<bool>(_buf);
        obj.will_delay = gm::wire::codec::readOptional<double>(_buf);
        obj.will_message_expiry = gm::wire::codec::readOptional<double>(_buf);
        obj.user_properties = gm::wire::codec::readOptional<std::vector<std::string>>(_buf);
        obj.receive_maximum = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.maximum_packet_size = gm::wire::codec::readOptional<double>(_buf);
        obj.topic_alias_maximum = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.tls_verify = gm::wire::codec::readOptional<bool>(_buf);
        obj.tls_ca_pem = gm::wire::codec::readOptional<std::string>(_buf);
        obj.tls_ca_file = gm::wire::codec::readOptional<std::string>(_buf);
        obj.tls_cert_pem = gm::wire::codec::readOptional<std::string>(_buf);
        obj.tls_key_pem = gm::wire::codec::readOptional<std::string>(_buf);
        obj.tls_key_password = gm::wire::codec::readOptional<std::string>(_buf);
        obj.tls_server_name = gm::wire::codec::readOptional<std::string>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MqttPublishOptions>(gm::byteio::IByteWriter& _buf, const gm_structs::MqttPublishOptions& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.qos);
        gm::wire::codec::writeValue(_buf, obj.retain);
        gm::wire::codec::writeValue(_buf, obj.message_expiry);
        gm::wire::codec::writeValue(_buf, obj.content_type);
        gm::wire::codec::writeValue(_buf, obj.response_topic);
        gm::wire::codec::writeValue(_buf, obj.correlation_data);
        gm::wire::codec::writeValue(_buf, obj.payload_is_utf8);
        gm::wire::codec::writeValue(_buf, obj.user_properties);
    }

    template<>
    inline gm_structs::MqttPublishOptions readValue<gm_structs::MqttPublishOptions>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MqttPublishOptions obj;
        obj.qos = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.retain = gm::wire::codec::readOptional<bool>(_buf);
        obj.message_expiry = gm::wire::codec::readOptional<double>(_buf);
        obj.content_type = gm::wire::codec::readOptional<std::string>(_buf);
        obj.response_topic = gm::wire::codec::readOptional<std::string>(_buf);
        obj.correlation_data = gm::wire::codec::readOptional<std::string>(_buf);
        obj.payload_is_utf8 = gm::wire::codec::readOptional<bool>(_buf);
        obj.user_properties = gm::wire::codec::readOptional<std::vector<std::string>>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MqttSubscribeOptions>(gm::byteio::IByteWriter& _buf, const gm_structs::MqttSubscribeOptions& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.qos);
        gm::wire::codec::writeValue(_buf, obj.no_local);
        gm::wire::codec::writeValue(_buf, obj.retain_as_published);
        gm::wire::codec::writeValue(_buf, obj.retain_handling);
        gm::wire::codec::writeValue(_buf, obj.subscription_id);
    }

    template<>
    inline gm_structs::MqttSubscribeOptions readValue<gm_structs::MqttSubscribeOptions>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MqttSubscribeOptions obj;
        obj.qos = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.no_local = gm::wire::codec::readOptional<bool>(_buf);
        obj.retain_as_published = gm::wire::codec::readOptional<bool>(_buf);
        obj.retain_handling = gm::wire::codec::readOptional<gm_enums::MqttRetainHandling>(_buf);
        obj.subscription_id = gm::wire::codec::readOptional<double>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MqttStatus>(gm::byteio::IByteWriter& _buf, const gm_structs::MqttStatus& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.client);
        gm::wire::codec::writeValue(_buf, obj.state);
        gm::wire::codec::writeValue(_buf, obj.session_present);
        gm::wire::codec::writeValue(_buf, obj.reason_code);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.reconnect_ms);
        gm::wire::codec::writeValue(_buf, obj.attempt);
        gm::wire::codec::writeValue(_buf, obj.version);
        gm::wire::codec::writeValue(_buf, obj.assigned_client_id);
        gm::wire::codec::writeValue(_buf, obj.server_keep_alive);
        gm::wire::codec::writeValue(_buf, obj.maximum_qos);
        gm::wire::codec::writeValue(_buf, obj.retain_available);
        gm::wire::codec::writeValue(_buf, obj.maximum_packet_size);
        gm::wire::codec::writeValue(_buf, obj.receive_maximum);
        gm::wire::codec::writeValue(_buf, obj.reason_string);
    }

    template<>
    inline gm_structs::MqttStatus readValue<gm_structs::MqttStatus>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MqttStatus obj;
        obj.client = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.state = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.session_present = gm::wire::codec::readValue<bool>(_buf);
        obj.reason_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::string>(_buf);
        obj.reconnect_ms = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.attempt = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.version = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.assigned_client_id = gm::wire::codec::readValue<std::string>(_buf);
        obj.server_keep_alive = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.maximum_qos = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.retain_available = gm::wire::codec::readValue<bool>(_buf);
        obj.maximum_packet_size = gm::wire::codec::readValue<double>(_buf);
        obj.receive_maximum = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.reason_string = gm::wire::codec::readValue<std::string>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MqttMessage>(gm::byteio::IByteWriter& _buf, const gm_structs::MqttMessage& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.client);
        gm::wire::codec::writeValue(_buf, obj.topic);
        gm::wire::codec::writeValue(_buf, obj.text);
        gm::wire::codec::writeValue(_buf, obj.payload);
        gm::wire::codec::writeValue(_buf, obj.size);
        gm::wire::codec::writeValue(_buf, obj.qos);
        gm::wire::codec::writeValue(_buf, obj.retain);
        gm::wire::codec::writeValue(_buf, obj.dup);
        gm::wire::codec::writeValue(_buf, obj.content_type);
        gm::wire::codec::writeValue(_buf, obj.response_topic);
        gm::wire::codec::writeValue(_buf, obj.correlation_data);
        gm::wire::codec::writeValue(_buf, obj.payload_format);
        gm::wire::codec::writeValue(_buf, obj.message_expiry);
        gm::wire::codec::writeValue(_buf, obj.subscription_ids);
        gm::wire::codec::writeValue(_buf, obj.user_properties);
    }

    template<>
    inline gm_structs::MqttMessage readValue<gm_structs::MqttMessage>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MqttMessage obj;
        obj.client = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.topic = gm::wire::codec::readValue<std::string>(_buf);
        obj.text = gm::wire::codec::readValue<std::string>(_buf);
        obj.payload = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.size = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.qos = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.retain = gm::wire::codec::readValue<bool>(_buf);
        obj.dup = gm::wire::codec::readValue<bool>(_buf);
        obj.content_type = gm::wire::codec::readValue<std::string>(_buf);
        obj.response_topic = gm::wire::codec::readValue<std::string>(_buf);
        obj.correlation_data = gm::wire::codec::readValue<std::string>(_buf);
        obj.payload_format = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message_expiry = gm::wire::codec::readValue<double>(_buf);
        obj.subscription_ids = gm::wire::codec::readVector<double>(_buf);
        obj.user_properties = gm::wire::codec::readVector<std::string>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MqttPublishResult>(gm::byteio::IByteWriter& _buf, const gm_structs::MqttPublishResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.client);
        gm::wire::codec::writeValue(_buf, obj.request);
        gm::wire::codec::writeValue(_buf, obj.ok);
        gm::wire::codec::writeValue(_buf, obj.result);
        gm::wire::codec::writeValue(_buf, obj.reason_code);
        gm::wire::codec::writeValue(_buf, obj.error);
    }

    template<>
    inline gm_structs::MqttPublishResult readValue<gm_structs::MqttPublishResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MqttPublishResult obj;
        obj.client = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.request = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.ok = gm::wire::codec::readValue<bool>(_buf);
        obj.result = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.reason_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::string>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MqttSubscribeResult>(gm::byteio::IByteWriter& _buf, const gm_structs::MqttSubscribeResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.client);
        gm::wire::codec::writeValue(_buf, obj.request);
        gm::wire::codec::writeValue(_buf, obj.ok);
        gm::wire::codec::writeValue(_buf, obj.result);
        gm::wire::codec::writeValue(_buf, obj.reason_codes);
        gm::wire::codec::writeValue(_buf, obj.error);
    }

    template<>
    inline gm_structs::MqttSubscribeResult readValue<gm_structs::MqttSubscribeResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MqttSubscribeResult obj;
        obj.client = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.request = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.ok = gm::wire::codec::readValue<bool>(_buf);
        obj.result = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.reason_codes = gm::wire::codec::readVector<double>(_buf);
        obj.error = gm::wire::codec::readValue<std::string>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::MqttOptions>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::MqttPublishOptions>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

    template<>
    struct gm_struct_traits<gm_structs::MqttSubscribeOptions>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 2;
    };

    template<>
    struct gm_struct_traits<gm_structs::MqttStatus>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 3;
    };

    template<>
    struct gm_struct_traits<gm_structs::MqttMessage>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 4;
    };

    template<>
    struct gm_struct_traits<gm_structs::MqttPublishResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 5;
    };

    template<>
    struct gm_struct_traits<gm_structs::MqttSubscribeResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 6;
    };

}

std::string mqtt_version();
std::string mqtt_last_error();
void mqtt_shutdown();
std::int32_t mqtt_payload_read(std::int32_t payload, gm::wire::GMBuffer dest, std::int32_t offset);
bool mqtt_payload_free(std::int32_t payload);
bool mqtt_topic_matches(std::string_view filter, std::string_view topic);
std::int32_t mqtt_create(std::string_view url, const std::optional<gm_structs::MqttOptions>& options, const gm::wire::GMFunction& on_status, const gm::wire::GMFunction& on_message);
std::int32_t mqtt_connect(std::int32_t client);
std::int32_t mqtt_disconnect(std::int32_t client, std::int32_t reason_code);
std::int32_t mqtt_destroy(std::int32_t client);
std::int32_t mqtt_get_state(std::int32_t client);
bool mqtt_is_connected(std::int32_t client);
std::int32_t mqtt_get_pending(std::int32_t client);
std::int32_t mqtt_publish(std::int32_t client, std::string_view topic, std::string_view payload, const std::optional<gm_structs::MqttPublishOptions>& options, const std::optional<gm::wire::GMFunction>& callback);
std::int32_t mqtt_publish_buffer(std::int32_t client, std::string_view topic, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size, const std::optional<gm_structs::MqttPublishOptions>& options, const std::optional<gm::wire::GMFunction>& callback);
std::int32_t mqtt_subscribe(std::int32_t client, std::string_view filter, const std::optional<gm_structs::MqttSubscribeOptions>& options, const std::optional<gm::wire::GMFunction>& callback);
std::int32_t mqtt_subscribe_multiple(std::int32_t client, const std::vector<std::string_view>& filters, const std::optional<gm_structs::MqttSubscribeOptions>& options, const std::optional<gm::wire::GMFunction>& callback);
std::int32_t mqtt_unsubscribe(std::int32_t client, std::string_view filter, const std::optional<gm::wire::GMFunction>& callback);
std::int32_t mqtt_unsubscribe_multiple(std::int32_t client, const std::vector<std::string_view>& filters, const std::optional<gm::wire::GMFunction>& callback);
