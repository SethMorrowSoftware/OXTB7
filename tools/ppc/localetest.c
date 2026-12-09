#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>
int main(void)
{
    CFLocaleRef loc = CFLocaleCopyCurrent();
    printf("locale=%p\n", loc);
    if (loc) {
        CFStringRef id = CFLocaleGetIdentifier(loc);
        printf("id=%p\n", id);
        if (id) {
            char buf[128];
            CFStringGetCString(id, buf, sizeof(buf), kCFStringEncodingUTF8);
            printf("id=%s len=%ld\n", buf, (long)CFStringGetLength(id));
        }
        CFRelease(loc);
    }
    return 0;
}
