#include "header.h"

#include <dlfcn.h>

void android_log(int priority, const char *tag, const char *message) {
    __android_log_write(priority, tag, message);
}

dispatch_get_main_queue_port_4CF_function lookup_dispatch_get_main_queue_port_4CF(void) {
    return (dispatch_get_main_queue_port_4CF_function)dlsym(
        RTLD_DEFAULT, "_dispatch_get_main_queue_port_4CF");
}

dispatch_main_queue_callback_4CF_function lookup_dispatch_main_queue_callback_4CF(void) {
    return (dispatch_main_queue_callback_4CF_function)dlsym(
        RTLD_DEFAULT, "_dispatch_main_queue_callback_4CF");
}
