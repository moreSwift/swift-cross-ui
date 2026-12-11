#include <android/log.h>
#include <android/looper.h>

// We use this forward declaration to call the app's main function without ever
// being given a handle to it.
int main(int argc, char **argv);

void android_log(int priority, const char *tag, const char *message);

// The functions libdispatch provides for CoreFoundation's run loop, with the
// types libdispatch's private/private.h declares them with (its
// dispatch_runloop_handle_t is an int on Linux and Android). CoreFoundation's
// CFRunLoop.c declares them the same way. They aren't public API, so they're
// looked up at runtime rather than linked against: the lookups return NULL
// if libdispatch doesn't have them.
typedef int (*dispatch_get_main_queue_port_4CF_function)(void);
typedef void (*dispatch_main_queue_callback_4CF_function)(void *msg);

dispatch_get_main_queue_port_4CF_function lookup_dispatch_get_main_queue_port_4CF(void);
dispatch_main_queue_callback_4CF_function lookup_dispatch_main_queue_callback_4CF(void);
