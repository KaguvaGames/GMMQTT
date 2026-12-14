package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMMQTTBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMMQTTInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMMQTT_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__GMMQTT_invocation_handler(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__GMMQTT_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__GMMQTT_queue_buffer(__arg_buffer, __arg_buffer_length);
    }
    public String __EXT_NATIVE__mqtt_version()
    {
        return __EXT_JNI__mqtt_version();
    }
    public String __EXT_NATIVE__mqtt_last_error()
    {
        return __EXT_JNI__mqtt_last_error();
    }
    public double __EXT_NATIVE__mqtt_shutdown()
    {
        return __EXT_JNI__mqtt_shutdown();
    }
    public double __EXT_NATIVE__mqtt_payload_read(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mqtt_payload_read(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mqtt_payload_free(double payload)
    {
        return __EXT_JNI__mqtt_payload_free(payload);
    }
    public double __EXT_NATIVE__mqtt_topic_matches(String filter, String topic)
    {
        return __EXT_JNI__mqtt_topic_matches(filter, topic);
    }
    public double __EXT_NATIVE__mqtt_create(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mqtt_create(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mqtt_connect(double client)
    {
        return __EXT_JNI__mqtt_connect(client);
    }
    public double __EXT_NATIVE__mqtt_disconnect(double client, double reason_code)
    {
        return __EXT_JNI__mqtt_disconnect(client, reason_code);
    }
    public double __EXT_NATIVE__mqtt_destroy(double client)
    {
        return __EXT_JNI__mqtt_destroy(client);
    }
    public double __EXT_NATIVE__mqtt_get_state(double client)
    {
        return __EXT_JNI__mqtt_get_state(client);
    }
    public double __EXT_NATIVE__mqtt_is_connected(double client)
    {
        return __EXT_JNI__mqtt_is_connected(client);
    }
    public double __EXT_NATIVE__mqtt_get_pending(double client)
    {
        return __EXT_JNI__mqtt_get_pending(client);
    }
    public double __EXT_NATIVE__mqtt_publish(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mqtt_publish(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mqtt_publish_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mqtt_publish_buffer(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mqtt_subscribe(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mqtt_subscribe(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mqtt_subscribe_multiple(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mqtt_subscribe_multiple(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mqtt_unsubscribe(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mqtt_unsubscribe(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mqtt_unsubscribe_multiple(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mqtt_unsubscribe_multiple(__arg_buffer, __arg_buffer_length);
    }
}