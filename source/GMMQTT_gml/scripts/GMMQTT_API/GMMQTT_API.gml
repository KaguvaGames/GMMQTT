// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum MqttResult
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
}

enum MqttState
{
    Disconnected = 0,
    Connecting = 1,
    Connected = 2,
    WaitingToReconnect = 3,
    Disconnecting = 4
}

enum MqttVersion
{
    V311 = 4,
    V5 = 5
}

enum MqttRetainHandling
{
    SendOnSubscribe = 0,
    SendIfNew = 1,
    DontSend = 2
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.MqttOptions}
 */
function MqttOptions() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3149637023;

    self.client_id = undefined;
    self.version = undefined;
    self.clean_start = undefined;
    self.keep_alive = undefined;
    self.session_expiry = undefined;
    self.username = undefined;
    self.password = undefined;
    self.connect_timeout_ms = undefined;
    self.auto_reconnect = undefined;
    self.reconnect_min_ms = undefined;
    self.reconnect_max_ms = undefined;
    self.resubscribe = undefined;
    self.max_queued = undefined;
    self.will_topic = undefined;
    self.will_payload = undefined;
    self.will_qos = undefined;
    self.will_retain = undefined;
    self.will_delay = undefined;
    self.will_message_expiry = undefined;
    self.user_properties = undefined;
    self.receive_maximum = undefined;
    self.maximum_packet_size = undefined;
    self.topic_alias_maximum = undefined;
    self.tls_verify = undefined;
    self.tls_ca_pem = undefined;
    self.tls_ca_file = undefined;
    self.tls_cert_pem = undefined;
    self.tls_key_pem = undefined;
    self.tls_key_password = undefined;
    self.tls_server_name = undefined;

}

/**
 * @returns {Struct.MqttPublishOptions}
 */
function MqttPublishOptions() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1556302036;

    self.qos = undefined;
    self.retain = undefined;
    self.message_expiry = undefined;
    self.content_type = undefined;
    self.response_topic = undefined;
    self.correlation_data = undefined;
    self.payload_is_utf8 = undefined;
    self.user_properties = undefined;

}

/**
 * @returns {Struct.MqttSubscribeOptions}
 */
function MqttSubscribeOptions() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 932029493;

    self.qos = undefined;
    self.no_local = undefined;
    self.retain_as_published = undefined;
    self.retain_handling = undefined;
    self.subscription_id = undefined;

}

/**
 * @returns {Struct.MqttStatus}
 */
function MqttStatus() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3350334669;

    self.client = undefined;
    self.state = undefined;
    self.session_present = undefined;
    self.reason_code = undefined;
    self.error = undefined;
    self.reconnect_ms = undefined;
    self.attempt = undefined;
    self.version = undefined;
    self.assigned_client_id = undefined;
    self.server_keep_alive = undefined;
    self.maximum_qos = undefined;
    self.retain_available = undefined;
    self.maximum_packet_size = undefined;
    self.receive_maximum = undefined;
    self.reason_string = undefined;

}

/**
 * @returns {Struct.MqttMessage}
 */
function MqttMessage() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1747625282;

    self.client = undefined;
    self.topic = undefined;
    self.text = undefined;
    self.payload = undefined;
    self.size = undefined;
    self.qos = undefined;
    self.retain = undefined;
    self.dup = undefined;
    self.content_type = undefined;
    self.response_topic = undefined;
    self.correlation_data = undefined;
    self.payload_format = undefined;
    self.message_expiry = undefined;
    self.subscription_ids = undefined;
    self.user_properties = undefined;

}

/**
 * @returns {Struct.MqttPublishResult}
 */
function MqttPublishResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2751313539;

    self.client = undefined;
    self.request = undefined;
    self.ok = undefined;
    self.result = undefined;
    self.reason_code = undefined;
    self.error = undefined;

}

/**
 * @returns {Struct.MqttSubscribeResult}
 */
function MqttSubscribeResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1091275124;

    self.client = undefined;
    self.request = undefined;
    self.ok = undefined;
    self.result = undefined;
    self.reason_codes = undefined;
    self.error = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __MqttOptions_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MqttOptions} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MqttOptions_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: client_id, type: optional<String>
        if (is_undefined(self.client_id))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.client_id)) show_error($"{_where} :: self.client_id expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.client_id));
            buffer_write(_buffer, buffer_string, self.client_id);
        }

        // field: version, type: optional<enum MqttVersion>
        if (is_undefined(self.version))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);

            if (!is_numeric(self.version)) show_error($"{_where} :: self.version expected number", true);
            buffer_write(_buffer, buffer_u64, self.version);
        }

        // field: clean_start, type: optional<Bool>
        if (is_undefined(self.clean_start))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.clean_start)) show_error($"{_where} :: self.clean_start expected bool", true);
            buffer_write(_buffer, buffer_bool, self.clean_start);
        }

        // field: keep_alive, type: optional<Int32>
        if (is_undefined(self.keep_alive))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.keep_alive)) show_error($"{_where} :: self.keep_alive expected number", true);
            buffer_write(_buffer, buffer_s32, self.keep_alive);
        }

        // field: session_expiry, type: optional<Float64>
        if (is_undefined(self.session_expiry))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.session_expiry)) show_error($"{_where} :: self.session_expiry expected number", true);
            buffer_write(_buffer, buffer_f64, self.session_expiry);
        }

        // field: username, type: optional<String>
        if (is_undefined(self.username))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.username)) show_error($"{_where} :: self.username expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.username));
            buffer_write(_buffer, buffer_string, self.username);
        }

        // field: password, type: optional<String>
        if (is_undefined(self.password))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.password)) show_error($"{_where} :: self.password expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.password));
            buffer_write(_buffer, buffer_string, self.password);
        }

        // field: connect_timeout_ms, type: optional<Int32>
        if (is_undefined(self.connect_timeout_ms))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.connect_timeout_ms)) show_error($"{_where} :: self.connect_timeout_ms expected number", true);
            buffer_write(_buffer, buffer_s32, self.connect_timeout_ms);
        }

        // field: auto_reconnect, type: optional<Bool>
        if (is_undefined(self.auto_reconnect))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.auto_reconnect)) show_error($"{_where} :: self.auto_reconnect expected bool", true);
            buffer_write(_buffer, buffer_bool, self.auto_reconnect);
        }

        // field: reconnect_min_ms, type: optional<Int32>
        if (is_undefined(self.reconnect_min_ms))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.reconnect_min_ms)) show_error($"{_where} :: self.reconnect_min_ms expected number", true);
            buffer_write(_buffer, buffer_s32, self.reconnect_min_ms);
        }

        // field: reconnect_max_ms, type: optional<Int32>
        if (is_undefined(self.reconnect_max_ms))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.reconnect_max_ms)) show_error($"{_where} :: self.reconnect_max_ms expected number", true);
            buffer_write(_buffer, buffer_s32, self.reconnect_max_ms);
        }

        // field: resubscribe, type: optional<Bool>
        if (is_undefined(self.resubscribe))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.resubscribe)) show_error($"{_where} :: self.resubscribe expected bool", true);
            buffer_write(_buffer, buffer_bool, self.resubscribe);
        }

        // field: max_queued, type: optional<Int32>
        if (is_undefined(self.max_queued))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.max_queued)) show_error($"{_where} :: self.max_queued expected number", true);
            buffer_write(_buffer, buffer_s32, self.max_queued);
        }

        // field: will_topic, type: optional<String>
        if (is_undefined(self.will_topic))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.will_topic)) show_error($"{_where} :: self.will_topic expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.will_topic));
            buffer_write(_buffer, buffer_string, self.will_topic);
        }

        // field: will_payload, type: optional<String>
        if (is_undefined(self.will_payload))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.will_payload)) show_error($"{_where} :: self.will_payload expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.will_payload));
            buffer_write(_buffer, buffer_string, self.will_payload);
        }

        // field: will_qos, type: optional<Int32>
        if (is_undefined(self.will_qos))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.will_qos)) show_error($"{_where} :: self.will_qos expected number", true);
            buffer_write(_buffer, buffer_s32, self.will_qos);
        }

        // field: will_retain, type: optional<Bool>
        if (is_undefined(self.will_retain))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.will_retain)) show_error($"{_where} :: self.will_retain expected bool", true);
            buffer_write(_buffer, buffer_bool, self.will_retain);
        }

        // field: will_delay, type: optional<Float64>
        if (is_undefined(self.will_delay))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.will_delay)) show_error($"{_where} :: self.will_delay expected number", true);
            buffer_write(_buffer, buffer_f64, self.will_delay);
        }

        // field: will_message_expiry, type: optional<Float64>
        if (is_undefined(self.will_message_expiry))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.will_message_expiry)) show_error($"{_where} :: self.will_message_expiry expected number", true);
            buffer_write(_buffer, buffer_f64, self.will_message_expiry);
        }

        // field: user_properties, type: optional<String[]>
        if (is_undefined(self.user_properties))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_array(self.user_properties)) show_error($"{_where} :: self.user_properties expected array", true);
            var __length__ = array_length(self.user_properties);
            buffer_write(_buffer, buffer_u32, __length__);
            for (var _i = 0; _i < __length__; ++_i)
            {
                if (!is_string(self.user_properties[_i])) show_error($"{_where} :: self.user_properties[_i] expected string", true);
                buffer_write(_buffer, buffer_u32, string_byte_length(self.user_properties[_i]));
                buffer_write(_buffer, buffer_string, self.user_properties[_i]);
            }
        }

        // field: receive_maximum, type: optional<Int32>
        if (is_undefined(self.receive_maximum))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.receive_maximum)) show_error($"{_where} :: self.receive_maximum expected number", true);
            buffer_write(_buffer, buffer_s32, self.receive_maximum);
        }

        // field: maximum_packet_size, type: optional<Float64>
        if (is_undefined(self.maximum_packet_size))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.maximum_packet_size)) show_error($"{_where} :: self.maximum_packet_size expected number", true);
            buffer_write(_buffer, buffer_f64, self.maximum_packet_size);
        }

        // field: topic_alias_maximum, type: optional<Int32>
        if (is_undefined(self.topic_alias_maximum))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.topic_alias_maximum)) show_error($"{_where} :: self.topic_alias_maximum expected number", true);
            buffer_write(_buffer, buffer_s32, self.topic_alias_maximum);
        }

        // field: tls_verify, type: optional<Bool>
        if (is_undefined(self.tls_verify))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.tls_verify)) show_error($"{_where} :: self.tls_verify expected bool", true);
            buffer_write(_buffer, buffer_bool, self.tls_verify);
        }

        // field: tls_ca_pem, type: optional<String>
        if (is_undefined(self.tls_ca_pem))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.tls_ca_pem)) show_error($"{_where} :: self.tls_ca_pem expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.tls_ca_pem));
            buffer_write(_buffer, buffer_string, self.tls_ca_pem);
        }

        // field: tls_ca_file, type: optional<String>
        if (is_undefined(self.tls_ca_file))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.tls_ca_file)) show_error($"{_where} :: self.tls_ca_file expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.tls_ca_file));
            buffer_write(_buffer, buffer_string, self.tls_ca_file);
        }

        // field: tls_cert_pem, type: optional<String>
        if (is_undefined(self.tls_cert_pem))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.tls_cert_pem)) show_error($"{_where} :: self.tls_cert_pem expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.tls_cert_pem));
            buffer_write(_buffer, buffer_string, self.tls_cert_pem);
        }

        // field: tls_key_pem, type: optional<String>
        if (is_undefined(self.tls_key_pem))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.tls_key_pem)) show_error($"{_where} :: self.tls_key_pem expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.tls_key_pem));
            buffer_write(_buffer, buffer_string, self.tls_key_pem);
        }

        // field: tls_key_password, type: optional<String>
        if (is_undefined(self.tls_key_password))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.tls_key_password)) show_error($"{_where} :: self.tls_key_password expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.tls_key_password));
            buffer_write(_buffer, buffer_string, self.tls_key_password);
        }

        // field: tls_server_name, type: optional<String>
        if (is_undefined(self.tls_server_name))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.tls_server_name)) show_error($"{_where} :: self.tls_server_name expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.tls_server_name));
            buffer_write(_buffer, buffer_string, self.tls_server_name);
        }

    }
}

/**
 * @func __MqttOptions_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MqttOptions}
 * @ignore
 */
function __MqttOptions_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MqttOptions();
    with (_inst)
    {
        // field: client_id, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.client_id = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.client_id = undefined;
        }

        // field: version, type: optional<enum MqttVersion>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.version = buffer_read(_buffer, buffer_u64);
        }
        else
        {
            self.version = undefined;
        }

        // field: clean_start, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.clean_start = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.clean_start = undefined;
        }

        // field: keep_alive, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.keep_alive = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.keep_alive = undefined;
        }

        // field: session_expiry, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.session_expiry = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.session_expiry = undefined;
        }

        // field: username, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.username = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.username = undefined;
        }

        // field: password, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.password = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.password = undefined;
        }

        // field: connect_timeout_ms, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.connect_timeout_ms = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.connect_timeout_ms = undefined;
        }

        // field: auto_reconnect, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.auto_reconnect = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.auto_reconnect = undefined;
        }

        // field: reconnect_min_ms, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.reconnect_min_ms = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.reconnect_min_ms = undefined;
        }

        // field: reconnect_max_ms, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.reconnect_max_ms = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.reconnect_max_ms = undefined;
        }

        // field: resubscribe, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.resubscribe = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.resubscribe = undefined;
        }

        // field: max_queued, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.max_queued = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.max_queued = undefined;
        }

        // field: will_topic, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.will_topic = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.will_topic = undefined;
        }

        // field: will_payload, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.will_payload = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.will_payload = undefined;
        }

        // field: will_qos, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.will_qos = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.will_qos = undefined;
        }

        // field: will_retain, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.will_retain = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.will_retain = undefined;
        }

        // field: will_delay, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.will_delay = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.will_delay = undefined;
        }

        // field: will_message_expiry, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.will_message_expiry = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.will_message_expiry = undefined;
        }

        // field: user_properties, type: optional<String[]>
        if (buffer_read(_buffer, buffer_bool))
        {
            var __length__ = buffer_read(_buffer, buffer_u32);
            self.user_properties = array_create(__length__);
            for (var _i = 0; _i < __length__; ++_i)
            {
                buffer_read(_buffer, buffer_u32);
                self.user_properties[_i] = buffer_read(_buffer, buffer_string);
            }
        }
        else
        {
            self.user_properties = undefined;
        }

        // field: receive_maximum, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.receive_maximum = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.receive_maximum = undefined;
        }

        // field: maximum_packet_size, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.maximum_packet_size = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.maximum_packet_size = undefined;
        }

        // field: topic_alias_maximum, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.topic_alias_maximum = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.topic_alias_maximum = undefined;
        }

        // field: tls_verify, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.tls_verify = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.tls_verify = undefined;
        }

        // field: tls_ca_pem, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.tls_ca_pem = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.tls_ca_pem = undefined;
        }

        // field: tls_ca_file, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.tls_ca_file = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.tls_ca_file = undefined;
        }

        // field: tls_cert_pem, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.tls_cert_pem = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.tls_cert_pem = undefined;
        }

        // field: tls_key_pem, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.tls_key_pem = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.tls_key_pem = undefined;
        }

        // field: tls_key_password, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.tls_key_password = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.tls_key_password = undefined;
        }

        // field: tls_server_name, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.tls_server_name = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.tls_server_name = undefined;
        }

    }

    return _inst;
}

/**
 * @func __MqttPublishOptions_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MqttPublishOptions} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MqttPublishOptions_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: qos, type: optional<Int32>
        if (is_undefined(self.qos))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.qos)) show_error($"{_where} :: self.qos expected number", true);
            buffer_write(_buffer, buffer_s32, self.qos);
        }

        // field: retain, type: optional<Bool>
        if (is_undefined(self.retain))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.retain)) show_error($"{_where} :: self.retain expected bool", true);
            buffer_write(_buffer, buffer_bool, self.retain);
        }

        // field: message_expiry, type: optional<Float64>
        if (is_undefined(self.message_expiry))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.message_expiry)) show_error($"{_where} :: self.message_expiry expected number", true);
            buffer_write(_buffer, buffer_f64, self.message_expiry);
        }

        // field: content_type, type: optional<String>
        if (is_undefined(self.content_type))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.content_type)) show_error($"{_where} :: self.content_type expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.content_type));
            buffer_write(_buffer, buffer_string, self.content_type);
        }

        // field: response_topic, type: optional<String>
        if (is_undefined(self.response_topic))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.response_topic)) show_error($"{_where} :: self.response_topic expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.response_topic));
            buffer_write(_buffer, buffer_string, self.response_topic);
        }

        // field: correlation_data, type: optional<String>
        if (is_undefined(self.correlation_data))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.correlation_data)) show_error($"{_where} :: self.correlation_data expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.correlation_data));
            buffer_write(_buffer, buffer_string, self.correlation_data);
        }

        // field: payload_is_utf8, type: optional<Bool>
        if (is_undefined(self.payload_is_utf8))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.payload_is_utf8)) show_error($"{_where} :: self.payload_is_utf8 expected bool", true);
            buffer_write(_buffer, buffer_bool, self.payload_is_utf8);
        }

        // field: user_properties, type: optional<String[]>
        if (is_undefined(self.user_properties))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_array(self.user_properties)) show_error($"{_where} :: self.user_properties expected array", true);
            var __length__ = array_length(self.user_properties);
            buffer_write(_buffer, buffer_u32, __length__);
            for (var _i = 0; _i < __length__; ++_i)
            {
                if (!is_string(self.user_properties[_i])) show_error($"{_where} :: self.user_properties[_i] expected string", true);
                buffer_write(_buffer, buffer_u32, string_byte_length(self.user_properties[_i]));
                buffer_write(_buffer, buffer_string, self.user_properties[_i]);
            }
        }

    }
}

/**
 * @func __MqttPublishOptions_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MqttPublishOptions}
 * @ignore
 */
function __MqttPublishOptions_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MqttPublishOptions();
    with (_inst)
    {
        // field: qos, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.qos = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.qos = undefined;
        }

        // field: retain, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.retain = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.retain = undefined;
        }

        // field: message_expiry, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.message_expiry = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.message_expiry = undefined;
        }

        // field: content_type, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.content_type = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.content_type = undefined;
        }

        // field: response_topic, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.response_topic = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.response_topic = undefined;
        }

        // field: correlation_data, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.correlation_data = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.correlation_data = undefined;
        }

        // field: payload_is_utf8, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.payload_is_utf8 = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.payload_is_utf8 = undefined;
        }

        // field: user_properties, type: optional<String[]>
        if (buffer_read(_buffer, buffer_bool))
        {
            var __length__ = buffer_read(_buffer, buffer_u32);
            self.user_properties = array_create(__length__);
            for (var _i = 0; _i < __length__; ++_i)
            {
                buffer_read(_buffer, buffer_u32);
                self.user_properties[_i] = buffer_read(_buffer, buffer_string);
            }
        }
        else
        {
            self.user_properties = undefined;
        }

    }

    return _inst;
}

/**
 * @func __MqttSubscribeOptions_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MqttSubscribeOptions} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MqttSubscribeOptions_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: qos, type: optional<Int32>
        if (is_undefined(self.qos))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.qos)) show_error($"{_where} :: self.qos expected number", true);
            buffer_write(_buffer, buffer_s32, self.qos);
        }

        // field: no_local, type: optional<Bool>
        if (is_undefined(self.no_local))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.no_local)) show_error($"{_where} :: self.no_local expected bool", true);
            buffer_write(_buffer, buffer_bool, self.no_local);
        }

        // field: retain_as_published, type: optional<Bool>
        if (is_undefined(self.retain_as_published))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.retain_as_published)) show_error($"{_where} :: self.retain_as_published expected bool", true);
            buffer_write(_buffer, buffer_bool, self.retain_as_published);
        }

        // field: retain_handling, type: optional<enum MqttRetainHandling>
        if (is_undefined(self.retain_handling))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);

            if (!is_numeric(self.retain_handling)) show_error($"{_where} :: self.retain_handling expected number", true);
            buffer_write(_buffer, buffer_u64, self.retain_handling);
        }

        // field: subscription_id, type: optional<Float64>
        if (is_undefined(self.subscription_id))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.subscription_id)) show_error($"{_where} :: self.subscription_id expected number", true);
            buffer_write(_buffer, buffer_f64, self.subscription_id);
        }

    }
}

/**
 * @func __MqttSubscribeOptions_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MqttSubscribeOptions}
 * @ignore
 */
function __MqttSubscribeOptions_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MqttSubscribeOptions();
    with (_inst)
    {
        // field: qos, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.qos = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.qos = undefined;
        }

        // field: no_local, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.no_local = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.no_local = undefined;
        }

        // field: retain_as_published, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.retain_as_published = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.retain_as_published = undefined;
        }

        // field: retain_handling, type: optional<enum MqttRetainHandling>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.retain_handling = buffer_read(_buffer, buffer_u64);
        }
        else
        {
            self.retain_handling = undefined;
        }

        // field: subscription_id, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.subscription_id = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.subscription_id = undefined;
        }

    }

    return _inst;
}

/**
 * @func __MqttStatus_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MqttStatus} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MqttStatus_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: client, type: Int32
        if (!is_numeric(self.client)) show_error($"{_where} :: self.client expected number", true);
        buffer_write(_buffer, buffer_s32, self.client);

        // field: state, type: Int32
        if (!is_numeric(self.state)) show_error($"{_where} :: self.state expected number", true);
        buffer_write(_buffer, buffer_s32, self.state);

        // field: session_present, type: Bool
        if (!is_bool(self.session_present)) show_error($"{_where} :: self.session_present expected bool", true);
        buffer_write(_buffer, buffer_bool, self.session_present);

        // field: reason_code, type: Int32
        if (!is_numeric(self.reason_code)) show_error($"{_where} :: self.reason_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.reason_code);

        // field: error, type: String
        if (!is_string(self.error)) show_error($"{_where} :: self.error expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.error));
        buffer_write(_buffer, buffer_string, self.error);

        // field: reconnect_ms, type: Int32
        if (!is_numeric(self.reconnect_ms)) show_error($"{_where} :: self.reconnect_ms expected number", true);
        buffer_write(_buffer, buffer_s32, self.reconnect_ms);

        // field: attempt, type: Int32
        if (!is_numeric(self.attempt)) show_error($"{_where} :: self.attempt expected number", true);
        buffer_write(_buffer, buffer_s32, self.attempt);

        // field: version, type: Int32
        if (!is_numeric(self.version)) show_error($"{_where} :: self.version expected number", true);
        buffer_write(_buffer, buffer_s32, self.version);

        // field: assigned_client_id, type: String
        if (!is_string(self.assigned_client_id)) show_error($"{_where} :: self.assigned_client_id expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.assigned_client_id));
        buffer_write(_buffer, buffer_string, self.assigned_client_id);

        // field: server_keep_alive, type: Int32
        if (!is_numeric(self.server_keep_alive)) show_error($"{_where} :: self.server_keep_alive expected number", true);
        buffer_write(_buffer, buffer_s32, self.server_keep_alive);

        // field: maximum_qos, type: Int32
        if (!is_numeric(self.maximum_qos)) show_error($"{_where} :: self.maximum_qos expected number", true);
        buffer_write(_buffer, buffer_s32, self.maximum_qos);

        // field: retain_available, type: Bool
        if (!is_bool(self.retain_available)) show_error($"{_where} :: self.retain_available expected bool", true);
        buffer_write(_buffer, buffer_bool, self.retain_available);

        // field: maximum_packet_size, type: Float64
        if (!is_numeric(self.maximum_packet_size)) show_error($"{_where} :: self.maximum_packet_size expected number", true);
        buffer_write(_buffer, buffer_f64, self.maximum_packet_size);

        // field: receive_maximum, type: Int32
        if (!is_numeric(self.receive_maximum)) show_error($"{_where} :: self.receive_maximum expected number", true);
        buffer_write(_buffer, buffer_s32, self.receive_maximum);

        // field: reason_string, type: String
        if (!is_string(self.reason_string)) show_error($"{_where} :: self.reason_string expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.reason_string));
        buffer_write(_buffer, buffer_string, self.reason_string);

    }
}

/**
 * @func __MqttStatus_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MqttStatus}
 * @ignore
 */
function __MqttStatus_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MqttStatus();
    with (_inst)
    {
        // field: client, type: Int32
        self.client = buffer_read(_buffer, buffer_s32);

        // field: state, type: Int32
        self.state = buffer_read(_buffer, buffer_s32);

        // field: session_present, type: Bool
        self.session_present = bool(buffer_read(_buffer, buffer_bool));

        // field: reason_code, type: Int32
        self.reason_code = buffer_read(_buffer, buffer_s32);

        // field: error, type: String
        buffer_read(_buffer, buffer_u32);
        self.error = buffer_read(_buffer, buffer_string);

        // field: reconnect_ms, type: Int32
        self.reconnect_ms = buffer_read(_buffer, buffer_s32);

        // field: attempt, type: Int32
        self.attempt = buffer_read(_buffer, buffer_s32);

        // field: version, type: Int32
        self.version = buffer_read(_buffer, buffer_s32);

        // field: assigned_client_id, type: String
        buffer_read(_buffer, buffer_u32);
        self.assigned_client_id = buffer_read(_buffer, buffer_string);

        // field: server_keep_alive, type: Int32
        self.server_keep_alive = buffer_read(_buffer, buffer_s32);

        // field: maximum_qos, type: Int32
        self.maximum_qos = buffer_read(_buffer, buffer_s32);

        // field: retain_available, type: Bool
        self.retain_available = bool(buffer_read(_buffer, buffer_bool));

        // field: maximum_packet_size, type: Float64
        self.maximum_packet_size = buffer_read(_buffer, buffer_f64);

        // field: receive_maximum, type: Int32
        self.receive_maximum = buffer_read(_buffer, buffer_s32);

        // field: reason_string, type: String
        buffer_read(_buffer, buffer_u32);
        self.reason_string = buffer_read(_buffer, buffer_string);

    }

    return _inst;
}

/**
 * @func __MqttMessage_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MqttMessage} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MqttMessage_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: client, type: Int32
        if (!is_numeric(self.client)) show_error($"{_where} :: self.client expected number", true);
        buffer_write(_buffer, buffer_s32, self.client);

        // field: topic, type: String
        if (!is_string(self.topic)) show_error($"{_where} :: self.topic expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.topic));
        buffer_write(_buffer, buffer_string, self.topic);

        // field: text, type: String
        if (!is_string(self.text)) show_error($"{_where} :: self.text expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.text));
        buffer_write(_buffer, buffer_string, self.text);

        // field: payload, type: Int32
        if (!is_numeric(self.payload)) show_error($"{_where} :: self.payload expected number", true);
        buffer_write(_buffer, buffer_s32, self.payload);

        // field: size, type: Int32
        if (!is_numeric(self.size)) show_error($"{_where} :: self.size expected number", true);
        buffer_write(_buffer, buffer_s32, self.size);

        // field: qos, type: Int32
        if (!is_numeric(self.qos)) show_error($"{_where} :: self.qos expected number", true);
        buffer_write(_buffer, buffer_s32, self.qos);

        // field: retain, type: Bool
        if (!is_bool(self.retain)) show_error($"{_where} :: self.retain expected bool", true);
        buffer_write(_buffer, buffer_bool, self.retain);

        // field: dup, type: Bool
        if (!is_bool(self.dup)) show_error($"{_where} :: self.dup expected bool", true);
        buffer_write(_buffer, buffer_bool, self.dup);

        // field: content_type, type: String
        if (!is_string(self.content_type)) show_error($"{_where} :: self.content_type expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.content_type));
        buffer_write(_buffer, buffer_string, self.content_type);

        // field: response_topic, type: String
        if (!is_string(self.response_topic)) show_error($"{_where} :: self.response_topic expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.response_topic));
        buffer_write(_buffer, buffer_string, self.response_topic);

        // field: correlation_data, type: String
        if (!is_string(self.correlation_data)) show_error($"{_where} :: self.correlation_data expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.correlation_data));
        buffer_write(_buffer, buffer_string, self.correlation_data);

        // field: payload_format, type: Int32
        if (!is_numeric(self.payload_format)) show_error($"{_where} :: self.payload_format expected number", true);
        buffer_write(_buffer, buffer_s32, self.payload_format);

        // field: message_expiry, type: Float64
        if (!is_numeric(self.message_expiry)) show_error($"{_where} :: self.message_expiry expected number", true);
        buffer_write(_buffer, buffer_f64, self.message_expiry);

        // field: subscription_ids, type: Float64[]
        if (!is_array(self.subscription_ids)) show_error($"{_where} :: self.subscription_ids expected array", true);
        var __length__ = array_length(self.subscription_ids);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.subscription_ids[_i])) show_error($"{_where} :: self.subscription_ids[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.subscription_ids[_i]);
        }

        // field: user_properties, type: String[]
        if (!is_array(self.user_properties)) show_error($"{_where} :: self.user_properties expected array", true);
        var __length__ = array_length(self.user_properties);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_string(self.user_properties[_i])) show_error($"{_where} :: self.user_properties[_i] expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.user_properties[_i]));
            buffer_write(_buffer, buffer_string, self.user_properties[_i]);
        }

    }
}

/**
 * @func __MqttMessage_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MqttMessage}
 * @ignore
 */
function __MqttMessage_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MqttMessage();
    with (_inst)
    {
        // field: client, type: Int32
        self.client = buffer_read(_buffer, buffer_s32);

        // field: topic, type: String
        buffer_read(_buffer, buffer_u32);
        self.topic = buffer_read(_buffer, buffer_string);

        // field: text, type: String
        buffer_read(_buffer, buffer_u32);
        self.text = buffer_read(_buffer, buffer_string);

        // field: payload, type: Int32
        self.payload = buffer_read(_buffer, buffer_s32);

        // field: size, type: Int32
        self.size = buffer_read(_buffer, buffer_s32);

        // field: qos, type: Int32
        self.qos = buffer_read(_buffer, buffer_s32);

        // field: retain, type: Bool
        self.retain = bool(buffer_read(_buffer, buffer_bool));

        // field: dup, type: Bool
        self.dup = bool(buffer_read(_buffer, buffer_bool));

        // field: content_type, type: String
        buffer_read(_buffer, buffer_u32);
        self.content_type = buffer_read(_buffer, buffer_string);

        // field: response_topic, type: String
        buffer_read(_buffer, buffer_u32);
        self.response_topic = buffer_read(_buffer, buffer_string);

        // field: correlation_data, type: String
        buffer_read(_buffer, buffer_u32);
        self.correlation_data = buffer_read(_buffer, buffer_string);

        // field: payload_format, type: Int32
        self.payload_format = buffer_read(_buffer, buffer_s32);

        // field: message_expiry, type: Float64
        self.message_expiry = buffer_read(_buffer, buffer_f64);

        // field: subscription_ids, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.subscription_ids = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.subscription_ids[_i] = buffer_read(_buffer, buffer_f64);
        }

        // field: user_properties, type: String[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.user_properties = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            buffer_read(_buffer, buffer_u32);
            self.user_properties[_i] = buffer_read(_buffer, buffer_string);
        }

    }

    return _inst;
}

/**
 * @func __MqttPublishResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MqttPublishResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MqttPublishResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: client, type: Int32
        if (!is_numeric(self.client)) show_error($"{_where} :: self.client expected number", true);
        buffer_write(_buffer, buffer_s32, self.client);

        // field: request, type: Int32
        if (!is_numeric(self.request)) show_error($"{_where} :: self.request expected number", true);
        buffer_write(_buffer, buffer_s32, self.request);

        // field: ok, type: Bool
        if (!is_bool(self.ok)) show_error($"{_where} :: self.ok expected bool", true);
        buffer_write(_buffer, buffer_bool, self.ok);

        // field: result, type: Int32
        if (!is_numeric(self.result)) show_error($"{_where} :: self.result expected number", true);
        buffer_write(_buffer, buffer_s32, self.result);

        // field: reason_code, type: Int32
        if (!is_numeric(self.reason_code)) show_error($"{_where} :: self.reason_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.reason_code);

        // field: error, type: String
        if (!is_string(self.error)) show_error($"{_where} :: self.error expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.error));
        buffer_write(_buffer, buffer_string, self.error);

    }
}

/**
 * @func __MqttPublishResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MqttPublishResult}
 * @ignore
 */
function __MqttPublishResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MqttPublishResult();
    with (_inst)
    {
        // field: client, type: Int32
        self.client = buffer_read(_buffer, buffer_s32);

        // field: request, type: Int32
        self.request = buffer_read(_buffer, buffer_s32);

        // field: ok, type: Bool
        self.ok = bool(buffer_read(_buffer, buffer_bool));

        // field: result, type: Int32
        self.result = buffer_read(_buffer, buffer_s32);

        // field: reason_code, type: Int32
        self.reason_code = buffer_read(_buffer, buffer_s32);

        // field: error, type: String
        buffer_read(_buffer, buffer_u32);
        self.error = buffer_read(_buffer, buffer_string);

    }

    return _inst;
}

/**
 * @func __MqttSubscribeResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MqttSubscribeResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MqttSubscribeResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: client, type: Int32
        if (!is_numeric(self.client)) show_error($"{_where} :: self.client expected number", true);
        buffer_write(_buffer, buffer_s32, self.client);

        // field: request, type: Int32
        if (!is_numeric(self.request)) show_error($"{_where} :: self.request expected number", true);
        buffer_write(_buffer, buffer_s32, self.request);

        // field: ok, type: Bool
        if (!is_bool(self.ok)) show_error($"{_where} :: self.ok expected bool", true);
        buffer_write(_buffer, buffer_bool, self.ok);

        // field: result, type: Int32
        if (!is_numeric(self.result)) show_error($"{_where} :: self.result expected number", true);
        buffer_write(_buffer, buffer_s32, self.result);

        // field: reason_codes, type: Float64[]
        if (!is_array(self.reason_codes)) show_error($"{_where} :: self.reason_codes expected array", true);
        var __length__ = array_length(self.reason_codes);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.reason_codes[_i])) show_error($"{_where} :: self.reason_codes[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.reason_codes[_i]);
        }

        // field: error, type: String
        if (!is_string(self.error)) show_error($"{_where} :: self.error expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.error));
        buffer_write(_buffer, buffer_string, self.error);

    }
}

/**
 * @func __MqttSubscribeResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MqttSubscribeResult}
 * @ignore
 */
function __MqttSubscribeResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MqttSubscribeResult();
    with (_inst)
    {
        // field: client, type: Int32
        self.client = buffer_read(_buffer, buffer_s32);

        // field: request, type: Int32
        self.request = buffer_read(_buffer, buffer_s32);

        // field: ok, type: Bool
        self.ok = bool(buffer_read(_buffer, buffer_bool));

        // field: result, type: Int32
        self.result = buffer_read(_buffer, buffer_s32);

        // field: reason_codes, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.reason_codes = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.reason_codes[_i] = buffer_read(_buffer, buffer_f64);
        }

        // field: error, type: String
        buffer_read(_buffer, buffer_u32);
        self.error = buffer_read(_buffer, buffer_string);

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function mqtt_version (no wrapper is required)


// Skipping function mqtt_last_error (no wrapper is required)


// Skipping function mqtt_shutdown (no wrapper is required)


/**
 * @param {Real} _payload
 * @param {Id.Buffer} _dest
 * @param {Real} _offset
 * @returns {Real}
 */
function mqtt_payload_read(_payload, _dest, _offset)
{
    var __available__ = __GMMQTT_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _payload, type: Int32
    if (!is_numeric(_payload)) show_error($"{_GMFUNCTION_} :: _payload expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _payload);

    // param: _dest, type: Buffer
    if (!buffer_exists(_dest)) show_error($"{_GMFUNCTION_} :: _dest expected Id.Buffer", true);
    __GMMQTT_queue_buffer(buffer_get_address(_dest), buffer_get_size(_dest));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = __mqtt_payload_read(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mqtt_payload_free (no wrapper is required)


// Skipping function mqtt_topic_matches (no wrapper is required)


/**
 * @param {String} _url
 * @param {Struct.MqttOptions} _options
 * @param {Function} _on_status
 * @param {Function} _on_message
 * @returns {Real}
 */
function mqtt_create(_url, _options, _on_status, _on_message)
{
    var __available__ = __GMMQTT_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMQTT_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _url, type: String
    if (!is_string(_url)) show_error($"{_GMFUNCTION_} :: _url expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_url));
    buffer_write(__args_buffer__, buffer_string, _url);

    // param: _options, type: optional<struct MqttOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 3149637023) show_error($"{_GMFUNCTION_} :: _options expected MqttOptions", true);
        __MqttOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _on_status, type: Function
    if (!is_callable(_on_status)) show_error($"{_GMFUNCTION_} :: _on_status expected callable type", true);
    var _on_status_handle = __ext_core_function_register(_on_status, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _on_status_handle);

    // param: _on_message, type: Function
    if (!is_callable(_on_message)) show_error($"{_GMFUNCTION_} :: _on_message expected callable type", true);
    var _on_message_handle = __ext_core_function_register(_on_message, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _on_message_handle);

    var __return_value__ = __mqtt_create(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mqtt_connect (no wrapper is required)


// Skipping function mqtt_disconnect (no wrapper is required)


// Skipping function mqtt_destroy (no wrapper is required)


// Skipping function mqtt_get_state (no wrapper is required)


// Skipping function mqtt_is_connected (no wrapper is required)


// Skipping function mqtt_get_pending (no wrapper is required)


/**
 * @param {Real} _client
 * @param {String} _topic
 * @param {String} _payload
 * @param {Struct.MqttPublishOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function mqtt_publish(_client, _topic, _payload, _options, _callback)
{
    var __available__ = __GMMQTT_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMQTT_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _client, type: Int32
    if (!is_numeric(_client)) show_error($"{_GMFUNCTION_} :: _client expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _client);

    // param: _topic, type: String
    if (!is_string(_topic)) show_error($"{_GMFUNCTION_} :: _topic expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_topic));
    buffer_write(__args_buffer__, buffer_string, _topic);

    // param: _payload, type: String
    if (!is_string(_payload)) show_error($"{_GMFUNCTION_} :: _payload expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_payload));
    buffer_write(__args_buffer__, buffer_string, _payload);

    // param: _options, type: optional<struct MqttPublishOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 1556302036) show_error($"{_GMFUNCTION_} :: _options expected MqttPublishOptions", true);
        __MqttPublishOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: optional<Function>
    if (is_undefined(_callback))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
        var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
        buffer_write(__args_buffer__, buffer_u64, _callback_handle);
    }

    var __return_value__ = __mqtt_publish(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _client
 * @param {String} _topic
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @param {Struct.MqttPublishOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function mqtt_publish_buffer(_client, _topic, _buffer, _offset, _size, _options, _callback)
{
    var __available__ = __GMMQTT_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMQTT_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _client, type: Int32
    if (!is_numeric(_client)) show_error($"{_GMFUNCTION_} :: _client expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _client);

    // param: _topic, type: String
    if (!is_string(_topic)) show_error($"{_GMFUNCTION_} :: _topic expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_topic));
    buffer_write(__args_buffer__, buffer_string, _topic);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMMQTT_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    // param: _options, type: optional<struct MqttPublishOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 1556302036) show_error($"{_GMFUNCTION_} :: _options expected MqttPublishOptions", true);
        __MqttPublishOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: optional<Function>
    if (is_undefined(_callback))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
        var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
        buffer_write(__args_buffer__, buffer_u64, _callback_handle);
    }

    var __return_value__ = __mqtt_publish_buffer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _client
 * @param {String} _filter
 * @param {Struct.MqttSubscribeOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function mqtt_subscribe(_client, _filter, _options, _callback)
{
    var __available__ = __GMMQTT_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMQTT_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _client, type: Int32
    if (!is_numeric(_client)) show_error($"{_GMFUNCTION_} :: _client expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _client);

    // param: _filter, type: String
    if (!is_string(_filter)) show_error($"{_GMFUNCTION_} :: _filter expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_filter));
    buffer_write(__args_buffer__, buffer_string, _filter);

    // param: _options, type: optional<struct MqttSubscribeOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 932029493) show_error($"{_GMFUNCTION_} :: _options expected MqttSubscribeOptions", true);
        __MqttSubscribeOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: optional<Function>
    if (is_undefined(_callback))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
        var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
        buffer_write(__args_buffer__, buffer_u64, _callback_handle);
    }

    var __return_value__ = __mqtt_subscribe(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _client
 * @param {Array[String]} _filters
 * @param {Struct.MqttSubscribeOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function mqtt_subscribe_multiple(_client, _filters, _options, _callback)
{
    var __available__ = __GMMQTT_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMQTT_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _client, type: Int32
    if (!is_numeric(_client)) show_error($"{_GMFUNCTION_} :: _client expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _client);

    // param: _filters, type: String[]
    if (!is_array(_filters)) show_error($"{_GMFUNCTION_} :: _filters expected array", true);
    var __length__ = array_length(_filters);
    buffer_write(__args_buffer__, buffer_u32, __length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        if (!is_string(_filters[_i])) show_error($"{_GMFUNCTION_} :: _filters[_i] expected string", true);
        buffer_write(__args_buffer__, buffer_u32, string_byte_length(_filters[_i]));
        buffer_write(__args_buffer__, buffer_string, _filters[_i]);
    }

    // param: _options, type: optional<struct MqttSubscribeOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 932029493) show_error($"{_GMFUNCTION_} :: _options expected MqttSubscribeOptions", true);
        __MqttSubscribeOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: optional<Function>
    if (is_undefined(_callback))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
        var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
        buffer_write(__args_buffer__, buffer_u64, _callback_handle);
    }

    var __return_value__ = __mqtt_subscribe_multiple(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _client
 * @param {String} _filter
 * @param {Function} _callback
 * @returns {Real}
 */
function mqtt_unsubscribe(_client, _filter, _callback)
{
    var __available__ = __GMMQTT_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMQTT_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _client, type: Int32
    if (!is_numeric(_client)) show_error($"{_GMFUNCTION_} :: _client expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _client);

    // param: _filter, type: String
    if (!is_string(_filter)) show_error($"{_GMFUNCTION_} :: _filter expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_filter));
    buffer_write(__args_buffer__, buffer_string, _filter);

    // param: _callback, type: optional<Function>
    if (is_undefined(_callback))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
        var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
        buffer_write(__args_buffer__, buffer_u64, _callback_handle);
    }

    var __return_value__ = __mqtt_unsubscribe(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _client
 * @param {Array[String]} _filters
 * @param {Function} _callback
 * @returns {Real}
 */
function mqtt_unsubscribe_multiple(_client, _filters, _callback)
{
    var __available__ = __GMMQTT_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMQTT_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _client, type: Int32
    if (!is_numeric(_client)) show_error($"{_GMFUNCTION_} :: _client expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _client);

    // param: _filters, type: String[]
    if (!is_array(_filters)) show_error($"{_GMFUNCTION_} :: _filters expected array", true);
    var __length__ = array_length(_filters);
    buffer_write(__args_buffer__, buffer_u32, __length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        if (!is_string(_filters[_i])) show_error($"{_GMFUNCTION_} :: _filters[_i] expected string", true);
        buffer_write(__args_buffer__, buffer_u32, string_byte_length(_filters[_i]));
        buffer_write(__args_buffer__, buffer_string, _filters[_i]);
    }

    // param: _callback, type: optional<Function>
    if (is_undefined(_callback))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
        var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
        buffer_write(__args_buffer__, buffer_u64, _callback_handle);
    }

    var __return_value__ = __mqtt_unsubscribe_multiple(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/// @ignore
function __GMMQTT_get_decoders()
{
    static __decoders__ = [
        __MqttOptions_decode,
        __MqttPublishOptions_decode,
        __MqttSubscribeOptions_decode,
        __MqttStatus_decode,
        __MqttMessage_decode,
        __MqttPublishResult_decode,
        __MqttSubscribeResult_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMMQTT_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(function(_buffer, _size) {
        // GMMQTT (tools/sync_yy.py): HTML5 can't pass an extension function as a value, and reads strings only
        // up to the buffer's used size, which the extension's bytes don't move.
        var _n = __GMMQTT_invocation_handler(_buffer, _size);
        if (_n > 0 && os_browser != browser_not_a_browser)
        {
            var _async = __ext_core_get_async_buffer();
            buffer_poke(_async, 0, buffer_u8, 254);
            buffer_set_used_size(_async, _n);
        }
        return _n;
    }, __GMMQTT_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMMQTT_is_available()
{
    static __available__ = extension_exists("GMMQTT");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export MqttResult, MqttState, MqttVersion, MqttRetainHandling, MqttOptions, MqttPublishOptions, MqttSubscribeOptions, MqttStatus, MqttMessage, MqttPublishResult, MqttSubscribeResult, mqtt_payload_read, mqtt_create, mqtt_publish, mqtt_publish_buffer, mqtt_subscribe, mqtt_subscribe_multiple, mqtt_unsubscribe, mqtt_unsubscribe_multiple
