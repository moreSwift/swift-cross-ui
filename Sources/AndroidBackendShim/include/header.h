#include <android/log.h>
#include <android/looper.h>

// We use this forward declaration to call the app's main function without ever
// being given a handle to it.
int main(int argc, char **argv);

void android_log(int priority, const char *tag, const char *message);
