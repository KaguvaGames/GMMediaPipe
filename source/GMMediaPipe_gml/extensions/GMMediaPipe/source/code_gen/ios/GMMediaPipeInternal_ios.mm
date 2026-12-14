// ##### extgen :: Auto-generated file do not edit!! #####

#import "GMMediaPipeInternal_ios.h"
#import "native/GMMediaPipeInternal_exports.h"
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

@implementation GMMediaPipeInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMMediaPipeInternal class];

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

- (char*)__EXT_NATIVE__mediapipe_get_version
{
    return __EXT_NATIVE__mediapipe_get_version();
}
- (char*)__EXT_NATIVE__mediapipe_get_library_version
{
    return __EXT_NATIVE__mediapipe_get_library_version();
}
- (double)__EXT_NATIVE__mediapipe_get_availability
{
    return __EXT_NATIVE__mediapipe_get_availability();
}
- (char*)__EXT_NATIVE__mediapipe_last_error
{
    return __EXT_NATIVE__mediapipe_last_error();
}
- (double)__EXT_NATIVE__mediapipe_task_create:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mediapipe_task_create(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_task_create_from_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mediapipe_task_create_from_buffer(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_task_set_listener:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mediapipe_task_set_listener(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_task_clear_listener:(double)task
{
    return __EXT_NATIVE__mediapipe_task_clear_listener(task);
}
- (double)__EXT_NATIVE__mediapipe_task_destroy:(double)task
{
    return __EXT_NATIVE__mediapipe_task_destroy(task);
}
- (double)__EXT_NATIVE__mediapipe_destroy_all
{
    return __EXT_NATIVE__mediapipe_destroy_all();
}
- (double)__EXT_NATIVE__mediapipe_task_is_valid:(double)task
{
    return __EXT_NATIVE__mediapipe_task_is_valid(task);
}
- (double)__EXT_NATIVE__mediapipe_task_is_ready:(double)task
{
    return __EXT_NATIVE__mediapipe_task_is_ready(task);
}
- (double)__EXT_NATIVE__mediapipe_task_get_stats:(double)task arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE__mediapipe_task_get_stats(task, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_task_label_count:(double)task
{
    return __EXT_NATIVE__mediapipe_task_label_count(task);
}
- (char*)__EXT_NATIVE__mediapipe_task_get_label:(double)task arg1:(double)index
{
    return __EXT_NATIVE__mediapipe_task_get_label(task, index);
}
- (double)__EXT_NATIVE__mediapipe_detect_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mediapipe_detect_buffer(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_submit_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mediapipe_submit_buffer(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_task_set_camera:(double)task arg1:(double)camera
{
    return __EXT_NATIVE__mediapipe_task_set_camera(task, camera);
}
- (double)__EXT_NATIVE__mediapipe_task_get_camera:(double)task
{
    return __EXT_NATIVE__mediapipe_task_get_camera(task);
}
- (double)__EXT_NATIVE__mediapipe_result_is_valid:(double)result
{
    return __EXT_NATIVE__mediapipe_result_is_valid(result);
}
- (double)__EXT_NATIVE__mediapipe_result_free:(double)result
{
    return __EXT_NATIVE__mediapipe_result_free(result);
}
- (double)__EXT_NATIVE__mediapipe_result_get_info:(double)result arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE__mediapipe_result_get_info(result, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_result_data_count:(double)result arg1:(double)data arg2:(double)item
{
    return __EXT_NATIVE__mediapipe_result_data_count(result, data, item);
}
- (double)__EXT_NATIVE__mediapipe_result_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mediapipe_result_read(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_result_category_count:(double)result arg1:(double)kind arg2:(double)item
{
    return __EXT_NATIVE__mediapipe_result_category_count(result, kind, item);
}
- (double)__EXT_NATIVE__mediapipe_result_get_category:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length
{
    return __EXT_NATIVE__mediapipe_result_get_category(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__mediapipe_result_read_mask:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__mediapipe_result_read_mask(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__GMMediaPipe_invocation_handler:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMMediaPipe_invocation_handler(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__GMMediaPipe_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMMediaPipe_queue_buffer(__arg_buffer, __arg_buffer_length);
}
@end

