// ##### extgen :: Auto-generated file do not edit!! #####

#import <Foundation/Foundation.h>

@interface GMMQTTInternal : NSObject
- (char*)__EXT_NATIVE__mqtt_version;
- (char*)__EXT_NATIVE__mqtt_last_error;
- (double)__EXT_NATIVE__mqtt_shutdown;
- (double)__EXT_NATIVE__mqtt_payload_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mqtt_payload_free:(double)payload;
- (double)__EXT_NATIVE__mqtt_topic_matches:(char*)filter arg1:(char*)topic;
- (double)__EXT_NATIVE__mqtt_create:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mqtt_connect:(double)client;
- (double)__EXT_NATIVE__mqtt_disconnect:(double)client arg1:(double)reason_code;
- (double)__EXT_NATIVE__mqtt_destroy:(double)client;
- (double)__EXT_NATIVE__mqtt_get_state:(double)client;
- (double)__EXT_NATIVE__mqtt_is_connected:(double)client;
- (double)__EXT_NATIVE__mqtt_get_pending:(double)client;
- (double)__EXT_NATIVE__mqtt_publish:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mqtt_publish_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mqtt_subscribe:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mqtt_subscribe_multiple:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mqtt_unsubscribe:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mqtt_unsubscribe_multiple:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__GMMQTT_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__GMMQTT_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
@end

