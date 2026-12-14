// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMMQTT_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMMQTT_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT char* __EXT_NATIVE__mqtt_version();
GMEXPORT char* __EXT_NATIVE__mqtt_last_error();
GMEXPORT double __EXT_NATIVE__mqtt_shutdown();
GMEXPORT double __EXT_NATIVE__mqtt_payload_read(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mqtt_payload_free(double payload);
GMEXPORT double __EXT_NATIVE__mqtt_topic_matches(char* filter, char* topic);
GMEXPORT double __EXT_NATIVE__mqtt_create(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mqtt_connect(double client);
GMEXPORT double __EXT_NATIVE__mqtt_disconnect(double client, double reason_code);
GMEXPORT double __EXT_NATIVE__mqtt_destroy(double client);
GMEXPORT double __EXT_NATIVE__mqtt_get_state(double client);
GMEXPORT double __EXT_NATIVE__mqtt_is_connected(double client);
GMEXPORT double __EXT_NATIVE__mqtt_get_pending(double client);
GMEXPORT double __EXT_NATIVE__mqtt_publish(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mqtt_publish_buffer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mqtt_subscribe(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mqtt_subscribe_multiple(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mqtt_unsubscribe(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mqtt_unsubscribe_multiple(char* __arg_buffer, double __arg_buffer_length);

