/**
 * @function_partial mqtt_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mqtt_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mqtt_shutdown
 * @function_end
 */

/**
 * @function_partial mqtt_payload_read
 * @param {Real} payload
 * @param {Buffer} dest
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_payload_free
 * @param {Real} payload
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mqtt_topic_matches
 * @param {String} filter
 * @param {String} topic
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mqtt_create
 * @param {String} url
 * @param {Struct.MqttOptions} [options]
 * @param {Function} on_status
 * @param {Function} on_message
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_connect
 * @param {Real} client
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_disconnect
 * @param {Real} client
 * @param {Real} reason_code
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_destroy
 * @param {Real} client
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_get_state
 * @param {Real} client
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_is_connected
 * @param {Real} client
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mqtt_get_pending
 * @param {Real} client
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_publish
 * @param {Real} client
 * @param {String} topic
 * @param {String} payload
 * @param {Struct.MqttPublishOptions} [options]
 * @param {Function} [callback]
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_publish_buffer
 * @param {Real} client
 * @param {String} topic
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @param {Struct.MqttPublishOptions} [options]
 * @param {Function} [callback]
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_subscribe
 * @param {Real} client
 * @param {String} filter
 * @param {Struct.MqttSubscribeOptions} [options]
 * @param {Function} [callback]
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_subscribe_multiple
 * @param {Real} client
 * @param {Array[String]} filters
 * @param {Struct.MqttSubscribeOptions} [options]
 * @param {Function} [callback]
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_unsubscribe
 * @param {Real} client
 * @param {String} filter
 * @param {Function} [callback]
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mqtt_unsubscribe_multiple
 * @param {Real} client
 * @param {Array[String]} filters
 * @param {Function} [callback]
 * @returns {Real}
 * @function_end
 */

/**
 * @struct_partial MqttOptions
 * @member {String} [client_id]
 * @member {Enum.MqttVersion} [version]
 * @member {Bool} [clean_start]
 * @member {Real} [keep_alive]
 * @member {Real} [session_expiry]
 * @member {String} [username]
 * @member {String} [password]
 * @member {Real} [connect_timeout_ms]
 * @member {Bool} [auto_reconnect]
 * @member {Real} [reconnect_min_ms]
 * @member {Real} [reconnect_max_ms]
 * @member {Bool} [resubscribe]
 * @member {Real} [max_queued]
 * @member {String} [will_topic]
 * @member {String} [will_payload]
 * @member {Real} [will_qos]
 * @member {Bool} [will_retain]
 * @member {Real} [will_delay]
 * @member {Real} [will_message_expiry]
 * @member {Array[String]} [user_properties]
 * @member {Real} [receive_maximum]
 * @member {Real} [maximum_packet_size]
 * @member {Real} [topic_alias_maximum]
 * @member {Bool} [tls_verify]
 * @member {String} [tls_ca_pem]
 * @member {String} [tls_ca_file]
 * @member {String} [tls_cert_pem]
 * @member {String} [tls_key_pem]
 * @member {String} [tls_key_password]
 * @member {String} [tls_server_name]
 * @struct_end
 */

/**
 * @struct_partial MqttPublishOptions
 * @member {Real} [qos]
 * @member {Bool} [retain]
 * @member {Real} [message_expiry]
 * @member {String} [content_type]
 * @member {String} [response_topic]
 * @member {String} [correlation_data]
 * @member {Bool} [payload_is_utf8]
 * @member {Array[String]} [user_properties]
 * @struct_end
 */

/**
 * @struct_partial MqttSubscribeOptions
 * @member {Real} [qos]
 * @member {Bool} [no_local]
 * @member {Bool} [retain_as_published]
 * @member {Enum.MqttRetainHandling} [retain_handling]
 * @member {Real} [subscription_id]
 * @struct_end
 */

/**
 * @struct_partial MqttStatus
 * @member {Real} client
 * @member {Real} state
 * @member {Bool} session_present
 * @member {Real} reason_code
 * @member {String} error
 * @member {Real} reconnect_ms
 * @member {Real} attempt
 * @member {Real} version
 * @member {String} assigned_client_id
 * @member {Real} server_keep_alive
 * @member {Real} maximum_qos
 * @member {Bool} retain_available
 * @member {Real} maximum_packet_size
 * @member {Real} receive_maximum
 * @member {String} reason_string
 * @struct_end
 */

/**
 * @struct_partial MqttMessage
 * @member {Real} client
 * @member {String} topic
 * @member {String} text
 * @member {Real} payload
 * @member {Real} size
 * @member {Real} qos
 * @member {Bool} retain
 * @member {Bool} dup
 * @member {String} content_type
 * @member {String} response_topic
 * @member {String} correlation_data
 * @member {Real} payload_format
 * @member {Real} message_expiry
 * @member {Array[Real]} subscription_ids
 * @member {Array[String]} user_properties
 * @struct_end
 */

/**
 * @struct_partial MqttPublishResult
 * @member {Real} client
 * @member {Real} request
 * @member {Bool} ok
 * @member {Real} result
 * @member {Real} reason_code
 * @member {String} error
 * @struct_end
 */

/**
 * @struct_partial MqttSubscribeResult
 * @member {Real} client
 * @member {Real} request
 * @member {Bool} ok
 * @member {Real} result
 * @member {Array[Real]} reason_codes
 * @member {String} error
 * @struct_end
 */

/**
 * @enum_partial MqttResult
 * @member Ok
 * @member InvalidClient
 * @member InvalidArgument
 * @member NotConnected
 * @member QueueFull
 * @member Unsupported
 * @member TooLarge
 * @member Failed
 * @member Cancelled
 * @member Timeout
 * @enum_end
 */

/**
 * @enum_partial MqttState
 * @member Disconnected
 * @member Connecting
 * @member Connected
 * @member WaitingToReconnect
 * @member Disconnecting
 * @enum_end
 */

/**
 * @enum_partial MqttVersion
 * @member V311
 * @member V5
 * @enum_end
 */

/**
 * @enum_partial MqttRetainHandling
 * @member SendOnSubscribe
 * @member SendIfNew
 * @member DontSend
 * @enum_end
 */

