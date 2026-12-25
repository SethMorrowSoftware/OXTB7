/*
 * x11_supplement.c - Missing X11 extension functions for Haiku
 *
 * The Haiku libX11.so.6 stub is missing XShape, XSync, and some
 * internal X11 functions that libgdk-x11-2.0.so.0 needs.
 */

#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/extensions/shape.h>
#include <X11/extensions/sync.h>
#include <X11/extensions/XKB.h>
#include <X11/extensions/XKBstr.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

/* === XShape extension stubs === */

Bool XShapeQueryExtension(Display *dpy, int *event_base, int *error_base)
{
    if (event_base) *event_base = 64;
    if (error_base) *error_base = 64;
    return True;
}

Status XShapeQueryVersion(Display *dpy, int *major, int *minor)
{
    if (major) *major = 1;
    if (minor) *minor = 0;
    return 1;
}

void XShapeCombineRegion(Display *dpy, Window dest, int dest_kind,
                         int x_off, int y_off, Region region, int op)
{
}

void XShapeCombineRectangles(Display *dpy, Window dest, int dest_kind,
                              int x_off, int y_off, XRectangle *rects,
                              int n_rects, int op, int ordering)
{
}

void XShapeCombineMask(Display *dpy, Window dest, int dest_kind,
                       int x_off, int y_off, Pixmap src, int op)
{
}

void XShapeCombineShape(Display *dpy, Window dest, int dest_kind,
                        int x_off, int y_off, Window src,
                        int src_kind, int op)
{
}

void XShapeOffsetShape(Display *dpy, Window dest, int dest_kind,
                       int x_off, int y_off)
{
}

Status XShapeQueryExtents(Display *dpy, Window dest, Bool *b_shaped,
                          int *xbs, int *ybs, unsigned int *wbs, unsigned int *hbs,
                          Bool *c_shaped, int *xcs, int *ycs,
                          unsigned int *wcs, unsigned int *hcs)
{
    if (b_shaped) *b_shaped = False;
    if (c_shaped) *c_shaped = True;
    return 1;
}

void XShapeSelectInput(Display *dpy, Window window, unsigned long mask)
{
}

unsigned long XShapeInputSelected(Display *dpy, Window window)
{
    return 0;
}

XRectangle *XShapeGetRectangles(Display *dpy, Window window, int kind,
                                int *count, int *ordering)
{
    if (count) *count = 0;
    return NULL;
}

/* === XSync extension stubs === */

void XSyncIntToValue(XSyncValue *pv, int v)
{
    memset(pv, 0, sizeof(*pv));
    pv->lo = v;
}

void XSyncIntsToValue(XSyncValue *pv, unsigned int hi, int lo)
{
    memset(pv, 0, sizeof(*pv));
    pv->hi = hi;
    pv->lo = lo;
}

Bool XSyncValueGreaterThan(XSyncValue a, XSyncValue b) { return False; }
Bool XSyncValueLessThan(XSyncValue a, XSyncValue b) { return False; }
Bool XSyncValueGreaterOrEqual(XSyncValue a, XSyncValue b) { return True; }
Bool XSyncValueLessOrEqual(XSyncValue a, XSyncValue b) { return True; }
Bool XSyncValueEqual(XSyncValue a, XSyncValue b) { return True; }
Bool XSyncValueIsNegative(XSyncValue v) { return False; }
Bool XSyncValueIsZero(XSyncValue v) { return True; }
Bool XSyncValueIsPositive(XSyncValue v) { return False; }
unsigned int XSyncValueLow32(XSyncValue v) { return v.lo; }
int XSyncValueHigh32(XSyncValue v) { return v.hi; }

void XSyncValueAdd(XSyncValue *presult, XSyncValue a, XSyncValue b, int *poverflow)
{
    *presult = a;
    if (poverflow) *poverflow = 0;
}

void XSyncValueSubtract(XSyncValue *presult, XSyncValue a, XSyncValue b, int *poverflow)
{
    *presult = a;
    if (poverflow) *poverflow = 0;
}

void XSyncMaxValue(XSyncValue *pv) { memset(pv, 0xff, sizeof(*pv)); }
void XSyncMinValue(XSyncValue *pv) { memset(pv, 0, sizeof(*pv)); }

Status XSyncQueryExtension(Display *dpy, int *event_base, int *error_base)
{
    if (event_base) *event_base = 80;
    if (error_base) *error_base = 80;
    return 1;
}

Status XSyncInitialize(Display *dpy, int *major, int *minor)
{
    if (major) *major = 3;
    if (minor) *minor = 0;
    return 1;
}

XSyncSystemCounter *XSyncListSystemCounters(Display *dpy, int *n)
{
    if (n) *n = 0;
    return NULL;
}

void XSyncFreeSystemCounterList(XSyncSystemCounter *list) {}

XSyncCounter XSyncCreateCounter(Display *dpy, XSyncValue value)
{
    return (XSyncCounter)1;
}

Status XSyncSetCounter(Display *dpy, XSyncCounter counter, XSyncValue value)
{
    return 1;
}

Status XSyncChangeCounter(Display *dpy, XSyncCounter counter, XSyncValue value)
{
    return 1;
}

Status XSyncDestroyCounter(Display *dpy, XSyncCounter counter)
{
    return 1;
}

Status XSyncQueryCounter(Display *dpy, XSyncCounter counter, XSyncValue *value)
{
    if (value) memset(value, 0, sizeof(*value));
    return 1;
}

Status XSyncAwait(Display *dpy, XSyncWaitCondition *list, int n) { return 1; }

XSyncAlarm XSyncCreateAlarm(Display *dpy, unsigned long mask,
                            XSyncAlarmAttributes *attrs)
{
    return (XSyncAlarm)1;
}

Status XSyncChangeAlarm(Display *dpy, XSyncAlarm alarm, unsigned long mask,
                        XSyncAlarmAttributes *attrs) { return 1; }

Status XSyncDestroyAlarm(Display *dpy, XSyncAlarm alarm) { return 1; }

Status XSyncQueryAlarm(Display *dpy, XSyncAlarm alarm,
                       XSyncAlarmAttributes *attrs) { return 1; }

Status XSyncSetPriority(Display *dpy, XID client, int priority) { return 1; }

Status XSyncGetPriority(Display *dpy, XID client, int *priority)
{
    if (priority) *priority = 0;
    return 1;
}

/* === Missing X11 internal functions === */

char *XBaseFontNameListOfFontSet(XFontSet font_set)
{
    return NULL;
}

/* Use void* for internal X11 types that aren't fully exposed */
void _XDeqAsyncHandler(Display *dpy, void *handler) {}
void _XEatData(Display *dpy, unsigned long n) {}
void _XRead32(Display *dpy, long *data, long len) {}

Status _XReply(Display *dpy, void *rep, int extra, Bool discard)
{
    return 1;
}

void *_XGetRequest(Display *dpy, unsigned char type, size_t len)
{
    return NULL;
}

int _XGetAsyncReply(Display *dpy, char *replbuf, void *rep,
                    void *elt, int len, int extra, Bool discard)
{
    return 1;
}

/* === XKB (X Keyboard Extension) stubs ===
 *
 * Haiku's Xlibe does not implement XKB.  GDK's X11 backend calls
 * XkbQueryExtension during initialisation and, if it returns True,
 * uses XkbGetMap / XkbGetState / etc.
 *
 * Originally these stubs returned False/NULL to tell GDK that XKB is
 * unavailable.  However, GDK's X11 backend has multiple code paths
 * that call XKB functions even when XkbQueryExtension returns False
 * (e.g. gtk_im_context_simple_filter_keypress, gdk_keymap_translate
 * _keyboard_state, _gdk_keymap_key_is_modifier).  When XkbGetMap
 * returns NULL, GDK either enters an infinite error loop or
 * dereferences the NULL pointer, causing an abort.
 *
 * The proper fix is to tell GDK that XKB IS available (return True
 * from XkbQueryExtension) and then return valid, zeroed structures
 * from XkbGetMap/XkbGetState.  GDK's XKB code then runs on the
 * zeroed data: no key mappings means no modifier translations, but
 * no crashes either.  Basic keyboard input still works through the
 * non-XKB fallback paths in the engine.
 *
 * We use the real XKBstr.h headers to ensure the structure layouts
 * match exactly what GDK expects.
 */

/* Allocate a zeroed XkbDescRec with all sub-structures allocated
 * and zeroed.  GDK accesses xkb->names, xkb->map, xkb->server, etc.
 * and dereferences them, so they must all be non-NULL.
 *
 * The XkbKeySym(d,k,n) macro expands to map->syms[key_sym_map[k].offset + n].
 * If syms is NULL, any keysym lookup crashes.  We must allocate and populate
 * the syms array with the same mapping as pc_keycode_to_keysym below.
 * Similarly, XkbCMKeyGroupWidth dereferences types[kt_index].num_levels,
 * so we need at least one key type with num_levels = 1. */

/* Forward declaration - defined below */
void XkbFreeKeyboard(XkbDescPtr xkb, unsigned int which, Bool free_all);

/* Standard Linux/PC keycode to keysym mapping (US layout, level 0).
 * Must match the table used by XKeycodeToKeysym below. */
static const KeySym pc_keycode_to_keysym[256] = {
    [9]   = 0xFF1B,  [10]  = 0x0031,  [11]  = 0x0032,  [12]  = 0x0033,
    [13]  = 0x0034,  [14]  = 0x0035,  [15]  = 0x0036,  [16]  = 0x0037,
    [17]  = 0x0038,  [18]  = 0x0039,  [19]  = 0x0030,  [20]  = 0x002D,
    [21]  = 0x003D,  [22]  = 0xFF08,  [23]  = 0xFF09,  [24]  = 0x0071,
    [25]  = 0x0077,  [26]  = 0x0065,  [27]  = 0x0072,  [28]  = 0x0074,
    [29]  = 0x0079,  [30]  = 0x0075,  [31]  = 0x0069,  [32]  = 0x006F,
    [33]  = 0x0070,  [34]  = 0x005B,  [35]  = 0x005D,  [36]  = 0xFF0D,
    [37]  = 0xFFE1,  [38]  = 0x0061,  [39]  = 0x0073,  [40]  = 0x0064,
    [41]  = 0x0066,  [42]  = 0x0067,  [43]  = 0x0068,  [44]  = 0x006A,
    [45]  = 0x006B,  [46]  = 0x006C,  [47]  = 0x003B,  [48]  = 0x0027,
    [49]  = 0x0060,  [50]  = 0xFFE2,  [51]  = 0x005C,  [52]  = 0x007A,
    [53]  = 0x0078,  [54]  = 0x0063,  [55]  = 0x0076,  [56]  = 0x0062,
    [57]  = 0x006E,  [58]  = 0x006D,  [59]  = 0x002C,  [60]  = 0x002E,
    [61]  = 0x002F,  [62]  = 0xFFE2,  [63]  = 0xFFE3,  [64]  = 0xFF13,
    [65]  = 0x0020,  [66]  = 0xFFE4,  [67]  = 0xFFBE,  [68]  = 0xFFBF,
    [69]  = 0xFFC0,  [70]  = 0xFFC1,  [71]  = 0xFFC2,  [72]  = 0xFFC3,
    [73]  = 0xFFC4,  [74]  = 0xFFC5,  [75]  = 0xFFC6,  [76]  = 0xFFC7,
    [77]  = 0xFFC8,  [78]  = 0xFFC9,  [79]  = 0xFF7E,  [80]  = 0xFF14,
    [81]  = 0xFF50,  [82]  = 0xFF52,  [83]  = 0xFF55,  [84]  = 0xFF51,
    [85]  = 0xFFB5,  [86]  = 0xFF53,  [87]  = 0xFF57,  [88]  = 0xFF54,
    [89]  = 0xFF56,  [90]  = 0xFF63,  [91]  = 0xFFFF,  [92]  = 0xFF65,
    [93]  = 0xFF52,  [94]  = 0xFF55,  [95]  = 0xFF51,  [96]  = 0xFF53,
    [97]  = 0xFF50,  [98]  = 0xFF54,  [99]  = 0xFF56,  [100] = 0xFF63,
    [101] = 0xFFFF,  [102] = 0xFFE5,  [103] = 0xFFB0,  [104] = 0xFFB1,
    [105] = 0xFFB2,  [106] = 0xFFB3,  [107] = 0xFFB4,  [108] = 0xFFB5,
    [109] = 0xFFB6,  [110] = 0xFFB7,  [111] = 0xFFB8,  [112] = 0xFFB9,
    [113] = 0xFFAE,  [114] = 0xFF7F,  [115] = 0xFF14,  [116] = 0xFFE9,
    [117] = 0xFFEA,  [118] = 0xFF09,  [119] = 0xFF0D,  [120] = 0xFF50,
    [121] = 0xFF52,  [122] = 0xFF55,  [123] = 0xFF53,  [124] = 0xFF54,
    [125] = 0xFF56,  [126] = 0xFF51,  [127] = 0xFF63,  [128] = 0xFFFF,
};

static XkbDescPtr alloc_xkb_desc(Display *dpy)
{
    XkbDescPtr xkb = (XkbDescPtr)calloc(1, sizeof(XkbDescRec));
    if (!xkb) return NULL;

    xkb->dpy = dpy;
    xkb->min_key_code = 8;
    xkb->max_key_code = 255;

    xkb->ctrls = (XkbControlsPtr)calloc(1, sizeof(XkbControlsRec));
    xkb->server = (XkbServerMapPtr)calloc(1, sizeof(XkbServerMapRec));
    xkb->map = (XkbClientMapPtr)calloc(1, sizeof(XkbClientMapRec));
    xkb->indicators = (XkbIndicatorPtr)calloc(1, sizeof(XkbIndicatorRec));
    xkb->names = (XkbNamesPtr)calloc(1, sizeof(XkbNamesRec));
    xkb->compat = (XkbCompatMapPtr)calloc(1, sizeof(XkbCompatMapRec));

    if (!xkb->ctrls || !xkb->server || !xkb->map ||
        !xkb->indicators || !xkb->names || !xkb->compat)
    {
        XkbFreeKeyboard(xkb, 0, True);
        return NULL;
    }

    /* GDK indexes into these arrays by keycode (0..max_key_code).
     * They must be non-NULL or GDK will crash dereferencing them. */
    int num_keys = xkb->max_key_code + 1;  /* 256 */

    /* Client map arrays */
    xkb->map->key_sym_map = (XkbSymMapPtr)calloc(num_keys, sizeof(XkbSymMapRec));
    xkb->map->modmap = (unsigned char *)calloc(num_keys, 1);

    /* Allocate the syms array (one KeySym per keycode) and populate it
     * with the same mapping as pc_keycode_to_keysym.  Without this,
     * XkbKeySym() dereferences a NULL pointer and crashes. */
    xkb->map->syms = (KeySym *)calloc(num_keys, sizeof(KeySym));
    xkb->map->size_syms = num_keys;
    xkb->map->num_syms = num_keys;

    /* Allocate one key type with num_levels=1 so XkbCMKeyGroupWidth()
     * doesn't dereference a NULL types pointer. */
    xkb->map->types = (XkbKeyTypePtr)calloc(1, sizeof(XkbKeyTypeRec));
    xkb->map->size_types = 1;
    xkb->map->num_types = 1;
    xkb->map->types[0].num_levels = 1;

    /* NOTE: We deliberately do NOT populate syms or key_sym_map with the
     * pc_keycode_to_keysym table.  That table uses Linux/evdev keycodes
     * which do not match the keycodes Haiku's Xlibe generates.  If we
     * populate syms, GDK's XKB translation returns wrong keysyms and the
     * Haiku fallback in lnxdclnx.cpp (which calls XKeycodeToKeysym) never
     * activates.  By leaving syms zeroed, GDK's XKB returns NoSymbol (0)
     * for every key, the Haiku fallback kicks in, and XKeycodeToKeysym
     * returns the correct keysym.  The arrays are still allocated (not
     * NULL) so GTK's key hash doesn't crash dereferencing a NULL pointer. */

    /* Server map arrays */
    xkb->server->behaviors = (XkbBehavior *)calloc(num_keys, sizeof(XkbBehavior));
    xkb->server->key_acts = (unsigned short *)calloc(num_keys, sizeof(unsigned short));
    xkb->server->explicit = (unsigned char *)calloc(num_keys, 1);
    xkb->server->vmodmap = (unsigned short *)calloc(num_keys, sizeof(unsigned short));

    if (!xkb->map->key_sym_map || !xkb->map->modmap || !xkb->map->syms ||
        !xkb->map->types ||
        !xkb->server->behaviors || !xkb->server->key_acts ||
        !xkb->server->explicit || !xkb->server->vmodmap)
    {
        XkbFreeKeyboard(xkb, 0, True);
        return NULL;
    }

    return xkb;
}

Bool XkbLibraryVersion(int *major_in_out, int *minor_in_out)
{
    if (major_in_out) *major_in_out = 1;
    if (minor_in_out) *minor_in_out = 0;
    return True;
}

Bool XkbQueryExtension(Display *dpy, int *opcode_rtrn,
                       int *event_base_rtrn, int *error_base_rtrn,
                       int *major_rtrn, int *minor_rtrn)
{
    if (opcode_rtrn) *opcode_rtrn = 0;
    if (event_base_rtrn) *event_base_rtrn = 0;
    if (error_base_rtrn) *error_base_rtrn = 0;
    if (major_rtrn) *major_rtrn = 1;
    if (minor_rtrn) *minor_rtrn = 0;
    return True;
}

Bool XkbSelectEvents(Display *dpy, unsigned int device_spec,
                     unsigned long bits, unsigned long details)
{
    return True;
}

Bool XkbSelectEventDetails(Display *dpy, unsigned int device_spec,
                           unsigned int event_type,
                           unsigned long bits_to_change,
                           unsigned long details_for_bits)
{
    return True;
}

Bool XkbSetDetectableAutoRepeat(Display *dpy, Bool detectable,
                                Bool *supported_rtrn)
{
    if (supported_rtrn) *supported_rtrn = True;
    return True;
}

XkbStatePtr XkbGetState(Display *dpy, unsigned int device_spec)
{
    XkbStatePtr state = (XkbStatePtr)calloc(1, sizeof(XkbStateRec));
    return state;
}

XkbDescPtr XkbGetMap(Display *dpy, unsigned int which,
                     unsigned int device_spec)
{
    return alloc_xkb_desc(dpy);
}

XkbDescPtr XkbGetUpdatedMap(Display *dpy, unsigned int which,
                            XkbDescPtr xkb)
{
    if (xkb) return xkb;
    return alloc_xkb_desc(dpy);
}

Status XkbGetControls(Display *dpy, unsigned long which, XkbDescPtr xkb)
{
    return 1;
}

Status XkbGetNames(Display *dpy, unsigned int which, XkbDescPtr xkb)
{
    return 1;
}

void XkbFreeKeyboard(XkbDescPtr xkb, unsigned int which, Bool free_all)
{
    if (!xkb) return;
    if (xkb->map) {
        free(xkb->map->key_sym_map);
        free(xkb->map->modmap);
        free(xkb->map->syms);
        free(xkb->map->types);
    }
    if (xkb->server) {
        free(xkb->server->behaviors);
        free(xkb->server->key_acts);
        free(xkb->server->explicit);
        free(xkb->server->vmodmap);
    }
    free(xkb->ctrls);
    free(xkb->server);
    free(xkb->map);
    free(xkb->indicators);
    free(xkb->names);
    free(xkb->compat);
    free(xkb);
}

Bool XkbBell(Display *dpy, Window win, int percent, int bell_class)
{
    return True;
}

/* === XKeycodeToKeysym override ===
 *
 * Haiku's Xlibe XKeycodeToKeysym returns 0 for keycodes < 0x20 (like
 * BackSpace at keycode 22) and doesn't map function/special keys properly.
 * Override it with a proper US PC keyboard mapping so GDK can translate
 * key events correctly.  This is exported and takes precedence over
 * libX11.so.6 because the supplement is preloaded first.
 *
 * The pc_keycode_to_keysym table is now defined above (before alloc_xkb_desc)
 * so it can be shared between the XKB keymap and this function.
 */

KeySym XKeycodeToKeysym(Display *dpy, unsigned int kc, int col)
{
    if (kc >= 256)
        return 0;
    return pc_keycode_to_keysym[kc];
}
