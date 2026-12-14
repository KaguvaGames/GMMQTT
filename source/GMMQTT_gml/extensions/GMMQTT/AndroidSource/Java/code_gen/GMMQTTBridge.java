package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMMQTTBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMMQTT");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMMQTT_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__GMMQTT_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native String __EXT_JNI__mqtt_version();
    public static native String __EXT_JNI__mqtt_last_error();
    public static native double __EXT_JNI__mqtt_shutdown();
    public static native double __EXT_JNI__mqtt_payload_read(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mqtt_payload_free(double payload);
    public static native double __EXT_JNI__mqtt_topic_matches(String filter, String topic);
    public static native double __EXT_JNI__mqtt_create(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mqtt_connect(double client);
    public static native double __EXT_JNI__mqtt_disconnect(double client, double reason_code);
    public static native double __EXT_JNI__mqtt_destroy(double client);
    public static native double __EXT_JNI__mqtt_get_state(double client);
    public static native double __EXT_JNI__mqtt_is_connected(double client);
    public static native double __EXT_JNI__mqtt_get_pending(double client);
    public static native double __EXT_JNI__mqtt_publish(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mqtt_publish_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mqtt_subscribe(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mqtt_subscribe_multiple(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mqtt_unsubscribe(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mqtt_unsubscribe_multiple(ByteBuffer __arg_buffer, double __arg_buffer_length);
}