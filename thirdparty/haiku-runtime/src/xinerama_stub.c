/*
 * xinerama_stub.c - libXinerama.so for Haiku
 *
 * Haiku has one screen: Xinerama is not active, and it lists none. As in
 * xrender_stub.c, it is written to do what the library that came with OXT
 * Lite 7 did.
 */

#include <stddef.h>

int XineramaIsActive(void *dpy) { return 0; }

void *XineramaQueryScreens(void *dpy, int *number)
{
    *number = 0;
    return NULL;
}
