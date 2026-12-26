/*
 * xrender_supplement.c - Missing XRender functions for Haiku stub
 *
 * The Haiku libXrender.so stub is missing:
 *   XRenderChangePicture
 *   XRenderFindFormat
 *   XRenderCreatePicture
 *
 * These are needed by libgdk-x11-2.0.so.0.
 * We implement them as no-ops / minimal stubs.
 */

#include <X11/Xlib.h>
#include <X11/extensions/Xrender.h>
#include <stdlib.h>

/* XRenderCreatePicture - returns a fake Picture handle */
Picture
XRenderCreatePicture(Display *dpy, Drawable drawable,
                      _Xconst XRenderPictFormat *format,
                      unsigned long valuemask,
                      _Xconst XRenderPictureAttributes *attributes)
{
    return (Picture)1;
}

/* XRenderChangePicture - no-op */
void
XRenderChangePicture(Display *dpy, Picture picture,
                      unsigned long valuemask,
                      _Xconst XRenderPictureAttributes *attributes)
{
}

/* XRenderFindFormat - returns a minimal format */
XRenderPictFormat *
XRenderFindFormat(Display *dpy, unsigned long mask,
                  _Xconst XRenderPictFormat *templ, int count)
{
    static XRenderPictFormat fmt;
    return &fmt;
}
