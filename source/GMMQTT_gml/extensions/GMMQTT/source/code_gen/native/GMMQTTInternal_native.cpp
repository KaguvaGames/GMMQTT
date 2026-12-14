// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMMQTTInternal_native.h"
#include "GMMQTTInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMMQTT_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMMQTT_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE__mqtt_version()
{
    static std::string __result;
    __result = mqtt_version();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__mqtt_last_error()
{
    static std::string __result;
    __result = mqtt_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__mqtt_shutdown()
{
    mqtt_shutdown();
    return 0;
}

GMEXPORT double __EXT_NATIVE__mqtt_payload_read(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: payload, type: Int32
    std::int32_t payload = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: dest, type: Buffer
    gm::wire::GMBuffer dest = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mqtt_payload_read(payload, dest, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_payload_free(double payload)
{
    auto&& __result = mqtt_payload_free(static_cast<std::int32_t>(payload));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_topic_matches(char* filter, char* topic)
{
    auto&& __result = mqtt_topic_matches(filter, topic);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_create(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: url, type: String
    std::string_view url = gm::wire::codec::readValue<std::string_view>(__br);

    // field: options, type: optional<struct MqttOptions>
    std::optional<gm_structs::MqttOptions> options = gm::wire::codec::readOptional<gm_structs::MqttOptions>(__br);

    // field: on_status, type: Function
    gm::wire::GMFunction on_status = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    // field: on_message, type: Function
    gm::wire::GMFunction on_message = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = mqtt_create(url, options, on_status, on_message);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_connect(double client)
{
    auto&& __result = mqtt_connect(static_cast<std::int32_t>(client));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_disconnect(double client, double reason_code)
{
    auto&& __result = mqtt_disconnect(static_cast<std::int32_t>(client), static_cast<std::int32_t>(reason_code));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_destroy(double client)
{
    auto&& __result = mqtt_destroy(static_cast<std::int32_t>(client));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_get_state(double client)
{
    auto&& __result = mqtt_get_state(static_cast<std::int32_t>(client));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_is_connected(double client)
{
    auto&& __result = mqtt_is_connected(static_cast<std::int32_t>(client));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_get_pending(double client)
{
    auto&& __result = mqtt_get_pending(static_cast<std::int32_t>(client));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_publish(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: client, type: Int32
    std::int32_t client = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: topic, type: String
    std::string_view topic = gm::wire::codec::readValue<std::string_view>(__br);

    // field: payload, type: String
    std::string_view payload = gm::wire::codec::readValue<std::string_view>(__br);

    // field: options, type: optional<struct MqttPublishOptions>
    std::optional<gm_structs::MqttPublishOptions> options = gm::wire::codec::readOptional<gm_structs::MqttPublishOptions>(__br);

    // field: callback, type: optional<Function>
    std::optional<gm::wire::GMFunction> callback = std::nullopt;
    if (gm::wire::codec::readValue<bool>(__br))
    {
        callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);
    }

    auto&& __result = mqtt_publish(client, topic, payload, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_publish_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: client, type: Int32
    std::int32_t client = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: topic, type: String
    std::string_view topic = gm::wire::codec::readValue<std::string_view>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: options, type: optional<struct MqttPublishOptions>
    std::optional<gm_structs::MqttPublishOptions> options = gm::wire::codec::readOptional<gm_structs::MqttPublishOptions>(__br);

    // field: callback, type: optional<Function>
    std::optional<gm::wire::GMFunction> callback = std::nullopt;
    if (gm::wire::codec::readValue<bool>(__br))
    {
        callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);
    }

    auto&& __result = mqtt_publish_buffer(client, topic, buffer, offset, size, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_subscribe(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: client, type: Int32
    std::int32_t client = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: filter, type: String
    std::string_view filter = gm::wire::codec::readValue<std::string_view>(__br);

    // field: options, type: optional<struct MqttSubscribeOptions>
    std::optional<gm_structs::MqttSubscribeOptions> options = gm::wire::codec::readOptional<gm_structs::MqttSubscribeOptions>(__br);

    // field: callback, type: optional<Function>
    std::optional<gm::wire::GMFunction> callback = std::nullopt;
    if (gm::wire::codec::readValue<bool>(__br))
    {
        callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);
    }

    auto&& __result = mqtt_subscribe(client, filter, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_subscribe_multiple(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: client, type: Int32
    std::int32_t client = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: filters, type: String[]
    std::vector<std::string_view> filters = gm::wire::codec::readVector<std::string_view>(__br);

    // field: options, type: optional<struct MqttSubscribeOptions>
    std::optional<gm_structs::MqttSubscribeOptions> options = gm::wire::codec::readOptional<gm_structs::MqttSubscribeOptions>(__br);

    // field: callback, type: optional<Function>
    std::optional<gm::wire::GMFunction> callback = std::nullopt;
    if (gm::wire::codec::readValue<bool>(__br))
    {
        callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);
    }

    auto&& __result = mqtt_subscribe_multiple(client, filters, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_unsubscribe(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: client, type: Int32
    std::int32_t client = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: filter, type: String
    std::string_view filter = gm::wire::codec::readValue<std::string_view>(__br);

    // field: callback, type: optional<Function>
    std::optional<gm::wire::GMFunction> callback = std::nullopt;
    if (gm::wire::codec::readValue<bool>(__br))
    {
        callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);
    }

    auto&& __result = mqtt_unsubscribe(client, filter, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mqtt_unsubscribe_multiple(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: client, type: Int32
    std::int32_t client = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: filters, type: String[]
    std::vector<std::string_view> filters = gm::wire::codec::readVector<std::string_view>(__br);

    // field: callback, type: optional<Function>
    std::optional<gm::wire::GMFunction> callback = std::nullopt;
    if (gm::wire::codec::readValue<bool>(__br))
    {
        callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);
    }

    auto&& __result = mqtt_unsubscribe_multiple(client, filters, callback);
    return static_cast<double>(__result);
}

