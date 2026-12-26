/*
 * xft_stub.c - libXft.so for Haiku
 *
 * The engine opens Xft when it is there. Text on Haiku is drawn through
 * Pango and cairo, so this one only says that it has no font. As in
 * xrender_stub.c, it is written to do what the library that came with OXT
 * Lite 7 did, and it ignores every argument.
 */

#include <stddef.h>

void *XftFontOpenName(void *dpy, int screen, const char *name) { return NULL; }
void XftFontClose(void *dpy, void *font) { }

void *XftDrawCreate(void *dpy, unsigned long drawable, void *visual, unsigned long colormap) { return NULL; }
void XftDrawDestroy(void *draw) { }
void XftDrawString8(void *draw, const void *color, void *font, int x, int y,
                    const unsigned char *string, int len) { }
