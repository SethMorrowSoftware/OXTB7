/*
 * cairo_xlib_stubs.c - Stub cairo_xlib functions for Haiku
 *
 * Haiku's system cairo doesn't include xlib surface support.
 * libgdk-x11-2.0.so.0 needs these 3 functions:
 *   cairo_xlib_surface_create
 *   cairo_xlib_surface_create_for_bitmap
 *   cairo_xlib_surface_set_size
 *
 * We implement them using cairo_image_surface as a fallback.
 */

#include <cairo/cairo.h>
#include <X11/Xlib.h>

cairo_surface_t *
cairo_xlib_surface_create(Display *dpy, Drawable drawable,
                           Visual *visual, int width, int height)
{
    return cairo_image_surface_create(CAIRO_FORMAT_ARGB32, width, height);
}

cairo_surface_t *
cairo_xlib_surface_create_for_bitmap(Display *dpy, Drawable drawable,
                                      Screen *screen, int width, int height)
{
    return cairo_image_surface_create(CAIRO_FORMAT_A1, width, height);
}

void
cairo_xlib_surface_set_size(cairo_surface_t *surface, int width, int height)
{
    /* no-op - image surface size is fixed at creation */
}
