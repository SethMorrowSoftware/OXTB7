/*
 * xrender_stub.c - libXrender.so for Haiku
 *
 * Xlibe has no XRender. libgdk-x11-2.0.so.0 needs these functions to load,
 * and asks XRenderQueryExtension first: it answers that there is none, so
 * GDK draws without it. The others do nothing and give 0 or NULL.
 * (xrender_supplement.c, which the engine loads too, has the rest.)
 *
 * OXT Lite 7 came with this library ready built. This is written to do what
 * that one did, so no X11 header is needed: every argument is ignored but
 * the two that XRenderQueryVersion sets.
 */

#include <stddef.h>

int XRenderQueryExtension(void *dpy, int *event_base, int *error_base) { return 0; }

int XRenderQueryVersion(void *dpy, int *major, int *minor)
{
    *major = 0;
    *minor = 0;
    return 0;
}

int XRenderQueryFormats(void *dpy) { return 0; }
int XRenderQuerySubpixelOrder(void *dpy, int screen) { return 0; }
int XRenderSetSubpixelOrder(void *dpy, int screen, int subpixel) { return 0; }

void *XRenderFindVisualFormat(void *dpy, const void *visual) { return NULL; }
void *XRenderFindFormat(void *dpy, unsigned long mask, const void *templ, int count) { return NULL; }
void *XRenderFindStandardFormat(void *dpy, int format) { return NULL; }

unsigned long XRenderCreatePicture(void *dpy, unsigned long drawable, const void *format,
                                   unsigned long valuemask, const void *attributes) { return 0; }
int XRenderChangePicture(void *dpy, unsigned long picture, unsigned long valuemask,
                         const void *attributes) { return 0; }
int XRenderSetPictureClipRectangles(void *dpy, unsigned long picture, int x, int y,
                                    const void *rects, int n) { return 0; }
void XRenderSetPictureFilter(void *dpy, unsigned long picture, const char *filter,
                             void *params, int n) { }
void XRenderSetTransform(void *dpy, unsigned long picture, void *transform) { }
void XRenderFreePicture(void *dpy, unsigned long picture) { }

int XRenderComposite(void *dpy, int op, unsigned long src, unsigned long mask, unsigned long dst,
                     int src_x, int src_y, int mask_x, int mask_y, int dst_x, int dst_y,
                     unsigned int width, unsigned int height) { return 0; }
int XRenderFillRectangles(void *dpy, int op, unsigned long dst, const void *color,
                          const void *rects, int n) { return 0; }

unsigned long XRenderCreateSolidFill(void *dpy, const void *color) { return 0; }
unsigned long XRenderCreateLinearGradient(void *dpy, const void *gradient, const void *stops,
                                          const void *colors, int n) { return 0; }
unsigned long XRenderCreateRadialGradient(void *dpy, const void *gradient, const void *stops,
                                          const void *colors, int n) { return 0; }
unsigned long XRenderCreateConicalGradient(void *dpy, const void *gradient, const void *stops,
                                           const void *colors, int n) { return 0; }

int XRenderParseDisplay(void *dpy, const char *spec, void *color) { return 0; }
