// ##### extgen :: Auto-generated file do not edit!! #####

#import "GMMQTTInternal_ios.h"
#import "native/GMMQTTInternal_exports.h"
#import <objc/runtime.h>


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@implementation GMMQTTInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMMQTTInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (char*)__EXT_NATIVE__mqtt_version
{
    return __EXT_NATIVE__mqtt_version();
}
- (char*)__EXT_NATIVE__mqtt_last_error
{
    return __EXT_NATIVE__mqtt_last_error();
}
- (double)__EXT_NATIVE__mqtt_shutdown
{
    return __EXT_NATIVE__mqtt_shutdown();
}
- (double)__EXT_NATIVE__mqtt_payload_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mqtt_payload_read(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mqtt_payload_free:(double)payload
{
    return __EXT_NATIVE__mqtt_payload_free(payload);
}
- (double)__EXT_NATIVE__mqtt_topic_matches:(char*)filter arg1:(char*)topic
{
    return __EXT_NATIVE__mqtt_topic_matches(filter, topic);
}
- (double)__EXT_NATIVE__mqtt_create:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mqtt_create(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mqtt_connect:(double)client
{
    return __EXT_NATIVE__mqtt_connect(client);
}
- (double)__EXT_NATIVE__mqtt_disconnect:(double)client arg1:(double)reason_code
{
    return __EXT_NATIVE__mqtt_disconnect(client, reason_code);
}
- (double)__EXT_NATIVE__mqtt_destroy:(double)client
{
    return __EXT_NATIVE__mqtt_destroy(client);
}
- (double)__EXT_NATIVE__mqtt_get_state:(double)client
{
    return __EXT_NATIVE__mqtt_get_state(client);
}
- (double)__EXT_NATIVE__mqtt_is_connected:(double)client
{
    return __EXT_NATIVE__mqtt_is_connected(client);
}
- (double)__EXT_NATIVE__mqtt_get_pending:(double)client
{
    return __EXT_NATIVE__mqtt_get_pending(client);
}
- (double)__EXT_NATIVE__mqtt_publish:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mqtt_publish(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mqtt_publish_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mqtt_publish_buffer(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mqtt_subscribe:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mqtt_subscribe(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mqtt_subscribe_multiple:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mqtt_subscribe_multiple(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mqtt_unsubscribe:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mqtt_unsubscribe(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mqtt_unsubscribe_multiple:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mqtt_unsubscribe_multiple(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__GMMQTT_invocation_handler:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMMQTT_invocation_handler(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__GMMQTT_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMMQTT_queue_buffer(__arg_buffer, __arg_buffer_length);
}
@end

