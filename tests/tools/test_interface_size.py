"""OXTB7 drawn larger on Linux: Preferences > Appearance > Interface size.

LittleNemo asked (forum p27808) for one IDE text size the rest of the IDE
scales from, and larger shape and paint tools in the Tools palette on a
large screen. Linux's engine draws every window at a pixelScale (its
screen's dpi / 96), and a script may set it, so Interface size sets it to
the screen's own times 100%, 125%, 150%, 175% or 200%
(libraries/oxtbtoolbar.livecodescript). 100% is the default and sets
nothing. Windows and macOS make windows larger through the desktop's own
display settings, and their engines cannot set the pixelScale.

OXT Lite 7 had turned Linux's pixelScale on, but only a new window was
made in the screen's pixels. Three things were wrong at a pixelScale far
from 1, each fixed in the engine:

  - text (libgraphics/src/lnxtext.cpp): Pango's FT2 renderer drew a line
    laid out under a scaling matrix with each glyph larger than its place,
    and moved the line down by the scale, cutting its bottom off. A line
    drawn at a scale is laid out in the screen's pixels now, in a copy of
    its font at the size times the scale. At a scale of 1 it is drawn as
    before. This is so whether or not a size is chosen: a screen whose
    density is not 96 dpi drew its text so too.
  - windows (engine/src/lnxstack.cpp, lnxdcs.cpp, lnxdclnx.cpp, lnxdce.cpp):
    a window a script moved or resized was given the stack's numbers as
    the screen's, and one the user moved was read back in the screen's.
  - screens (engine/src/lnxdc.cpp): the screenRect, the working screenRect
    and the windowBoundingRect were the screen's pixels, not a stack's.

The windows and screens are turned between the two only once a script has
set the pixelScale (MCLinuxScaledWindows), so a script that never sets it
sees the numbers it saw before.

The engine-run checks are tests/ide/scaled-text.livecodescript (snapshots
at 2 and 3 times) and tests/ide/interface-size.livecodescript (the menu and
the pixelScale), and the tour's interface-size step chooses 125% in the
whole IDE and checks each window on the screen.
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIB = os.path.join('ide', 'Tools', 'Toolset', 'libraries')


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding='utf-8-sig') as f:
        return f.read()


def code(text):
    """C++ without its comments"""
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    return re.sub(r'//[^\n]*', '', text)


def script_code(text):
    """LiveCode script without its -- comments"""
    return '\n'.join(re.sub(r'(^|\s)--.*$', '', line) for line in text.split('\n'))


def handler(text, name):
    m = re.search(r'^(?:private )?(?:on|command|function) %s\b.*?^end %s\b' % (name, name),
                  text, re.S | re.M)
    return m.group(0) if m else ''


def cpp_function(text, signature):
    i = text.find(signature)
    if i < 0:
        return ''
    j = text.find('\n}', i)
    return text[i:j + 2]


class ScaledText(unittest.TestCase):
    def setUp(self):
        self.src = code(read('libgraphics', 'src', 'lnxtext.cpp'))
        self.draw = cpp_function(self.src, 'void MCGContextDrawPlatformText(')

    def test_a_scaled_line_is_laid_out_in_a_scaled_font(self):
        self.assertIn('pango_font_description_copy(', self.draw)
        self.assertRegex(self.draw, r'pango_font_description_set_absolute_size\(\s*t_scaled_font,\s*'
                                    r'p_font \. size \* t_transform \. a \* PANGO_SCALE\)')
        # the layout keeps its own copy, so the scaled one is freed
        self.assertIn('pango_font_description_free(t_scaled_font)', self.draw)

    def test_only_a_uniform_scale_other_than_1_takes_the_new_path(self):
        m = re.search(r't_scaled_layout = (t_transform.*?);', self.draw, re.S)
        self.assertTrue(m)
        cond = ' '.join(m.group(1).split())
        for part in ('t_transform . b == 0', 't_transform . c == 0', 't_transform . a > 0',
                     'fabsf(t_transform . a - t_transform . d) < 1e-6', 't_transform . a != 1',
                     'p_font . size > 0'):
            self.assertIn(part, cond)

    def test_a_scaled_line_has_no_matrix_and_is_drawn_at_its_origin(self):
        self.assertRegex(self.draw, r'if \(t_scaled_layout\)\s*\{\s*t_ptransform \. xx = 1\.0; '
                                    r't_ptransform \. xy = 0\.0;\s*t_ptransform \. yx = 0\.0; '
                                    r't_ptransform \. yy = 1\.0;\s*t_ptransform \. x0 = 0\.0; '
                                    r't_ptransform \. y0 = 0\.0;')
        self.assertIn('pango_ft2_render_layout_line_subpixel(&t_ftbitmap, t_line,', self.draw)

    def test_a_line_at_1_is_drawn_as_before(self):
        # the old path is still there, whole: the matrix and the whole-pixel origin
        self.assertIn('t_ptransform . xx = t_transform . a;', self.draw)
        self.assertIn('t_ptransform . x0 = t_transform . tx;', self.draw)
        self.assertIn('pango_ft2_render_layout_line(&t_ftbitmap, t_line, -t_clipped_bounds . x, '
                      '-t_clipped_bounds . y);', self.draw)
        self.assertIn('MCGRectangleApplyAffineTransform(MCGRectangleMake(t_left, t_top, t_right - t_left, '
                      't_bottom - t_top), t_transform)', self.draw)

    def test_measuring_is_untouched(self):
        measure = cpp_function(self.src, 'MCGFloat __MCGContextMeasurePlatformText(')
        self.assertIn('pango_context_set_matrix(s_pango, &t_identity);', measure)
        self.assertNotIn('t_scaled', measure)

    def test_the_new_pango_calls_are_weak_linked(self):
        stubs = read('engine', 'src', 'linux.stubs')
        pango = stubs[stubs.index('\npango libpango-1.0.so.0'):]
        pango = pango[:pango.index('\n\n')]
        ft2 = stubs[stubs.index('\npangoft2 libpangoft2-1.0.so.0'):]
        ft2 = ft2[:ft2.index('\n\n')]
        self.assertIn('\tpango_font_description_copy: (pointer) -> (pointer)\n', pango)
        self.assertIn('\tpango_ft2_render_layout_line_subpixel: (pointer, pointer, integer, integer) -> ()\n', ft2)


class ScaledWindows(unittest.TestCase):
    def setUp(self):
        self.dc = code(read('engine', 'src', 'lnxdc.cpp'))

    def test_the_turn_waits_for_a_script_to_set_the_pixel_scale(self):
        self.assertIn('static bool s_logical_displays = false;', self.dc)
        scaled = cpp_function(self.dc, 'bool MCLinuxScaledWindows(void)')
        self.assertIn('return s_logical_displays && MCResGetPixelScale() > 0 && MCResGetPixelScale() != 1.0;',
                      scaled)
        change = cpp_function(self.dc, 'void MCResPlatformHandleScaleChange(void)')
        self.assertIn('s_logical_displays = true;', change)
        # and nothing else sets it
        self.assertEqual(self.dc.count('s_logical_displays = true'), 1)

    def test_a_rect_turned_there_and_back_is_the_rect_it_was(self):
        # rounding to the nearest pixel both ways: a window the window
        # manager reports back does not creep (Python's own rounding of the
        # engine's floorf(v * s + 0.5))
        import math

        def scaled(v, s):
            return math.floor(v * s + 0.5)
        for s in (1.042051, 1.302564, 1.563077, 1.823590, 2.084102, 1.7):
            for v in list(range(-40, 2000, 7)) + [1, 2, 3, 13, 125, 540, 740, 1280]:
                self.assertEqual(scaled(scaled(v, s), 1.0 / s), v, (v, s))

    def test_the_screens_are_in_the_stacks_pixels_once_turned(self):
        displays = cpp_function(self.dc, 'bool MCScreenDC::device_getdisplays(')
        self.assertRegex(displays, r'if \(s_logical_displays && MCResGetPixelScale\(\) > 0 && '
                                   r'MCResGetPixelScale\(\) != 1\.0\)')
        self.assertIn('t_displays[i].viewport = screentologicalrect(t_displays[i].viewport);', displays)
        self.assertIn('t_displays[i].workarea = screentologicalrect(t_displays[i].workarea);', displays)
        # after the work area and struts, which are the screen's pixels
        self.assertLess(displays.index('apply_partial_struts'), displays.index('screentologicalrect'))

    def test_a_moved_window_is_turned_both_ways(self):
        stack = code(read('engine', 'src', 'lnxstack.cpp'))
        setgeom = cpp_function(stack, 'MCRectangle MCStack::view_platform_setgeom(')
        # (view_device_rect is MCLinuxWindowToDevice but at a display scale:
        # StacksKeepTheirSize)
        self.assertIn('t_device = view_device_setgeom(view_device_rect(p_rect),', setgeom)
        self.assertIn('return MCLinuxWindowFromDevice(t_device);', setgeom)
        self.assertIn('t_device = MCLinuxWindowToDevice(p_view_rect);',
                      cpp_function(stack, 'MCRectangle MCStack::view_device_rect('))
        self.assertIn('return view_device_setgeom(p_rect, minwidth, minheight, maxwidth, maxheight);', setgeom)
        frame = cpp_function(stack, 'MCRectangle MCStack::view_platform_getwindowrect(')
        self.assertIn('MCLinuxWindowFromDevice(view_device_getwindowrect())', frame)
        # a new window's rect is the screen's already, so it goes to the device call
        self.assertNotRegex(stack, r'view_platform_setgeom\(t_rect\)')
        self.assertIn('view_device_setgeom(t_rect, minwidth, minheight, maxwidth, maxheight);', stack)

    def test_a_window_read_back_and_the_mouse_are_turned(self):
        dcs = code(read('engine', 'src', 'lnxdcs.cpp'))
        geometry = cpp_function(dcs, 'bool MCScreenDC::platform_getwindowgeometry(')
        self.assertIn('r_rect = MCLinuxWindowFromDevice(r_rect);', geometry)
        dce = code(read('engine', 'src', 'lnxdce.cpp'))
        self.assertIn('MCLinuxWindowFromDevice(MCU_make_rect(x, y, 0, 0))',
                      cpp_function(dce, 'void MCScreenDC::platform_querymouse('))
        self.assertIn('MCLinuxWindowToDevice(MCU_make_rect(x, y, 0, 0))',
                      cpp_function(dce, 'void MCScreenDC::platform_setmouse('))
        lnx = code(read('engine', 'src', 'lnxdclnx.cpp'))
        self.assertIn('t_geom.max_width = t_stack->view_device_size(t_stack->getmaxwidth());', lnx)

    def test_the_bounding_rect_follows_only_while_it_is_the_engines(self):
        change = cpp_function(self.dc, 'void MCResPlatformHandleScaleChange(void)')
        self.assertIn('if (MCU_equal_rect(MCwbr, s_wbr_default))', change)


class TheMenu(unittest.TestCase):
    def setUp(self):
        self.lib = script_code(read(LIB, 'oxtbtoolbar.livecodescript'))

    def test_the_five_sizes_and_the_default(self):
        self.assertIn('constant kSizes = "100,125,150,175,200"', self.lib)
        self.assertIn('return oxtbTmSetting(kSizePref, kSizes, "100")', handler(self.lib, 'oxtbInterfaceSize'))

    def test_the_constants_come_before_their_first_use(self):
        # a constant is known only below where it is declared
        for name in ('kSizePref', 'kSizes', 'kSizeMenu', 'kSizeLabel'):
            declared = self.lib.index('constant %s =' % name)
            used = re.search(r'\b%s\b' % name, self.lib)
            self.assertEqual(used.start(), declared + len('constant '), name)

    def test_linux_only(self):
        self.assertIn('return the platform is "Linux" and the usePixelScaling',
                      handler(self.lib, 'oxtbInterfaceSizable'))
        prefs = handler(self.lib, 'oxtbPrefsAppearance')
        self.assertIn('if oxtbInterfaceSizable() and there is no button kSizeMenu of tGroup then', prefs)

    def test_100_percent_sets_nothing(self):
        apply = handler(self.lib, 'oxtbInterfaceSizeApply')
        self.assertIn('if not oxtbInterfaceSizable() then exit oxtbInterfaceSizeApply', apply)
        self.assertIn('if abs(the pixelScale - tScale) <= 0.0001 then exit oxtbInterfaceSizeApply', apply)
        # (and before anything is set: the stacks' display scales, then the pixelScale)
        exit_at = apply.index('if abs(the pixelScale - tScale) <= 0.0001 then exit oxtbInterfaceSizeApply')
        self.assertLess(exit_at, apply.index('oxtbInterfaceStackScale'))
        self.assertLess(exit_at, apply.index('set the pixelScale to tScale'))

    def test_the_screens_own_scale_is_kept_from_before_any_change(self):
        base = handler(self.lib, 'oxtbInterfaceBaseScale')
        self.assertIn('if sBaseScale is empty then put the pixelScale into sBaseScale', base)
        self.assertIn('put oxtbInterfaceBaseScale() * oxtbInterfaceSize() / 100 into tScale',
                      handler(self.lib, 'oxtbInterfaceSizeApply'))

    def test_only_oxtb7s_windows_are_moved(self):
        onscreen = handler(self.lib, 'oxtbInterfaceOnScreen')
        self.assertIn('if not (the effective filename of stack tStack begins with tToolset) then next repeat',
                      onscreen)

    def test_it_is_applied_as_oxtb7_starts(self):
        back = read(LIB, 'revbackscriptlibrary.livecodescript')
        load = handler(back, 'revLoadLibrary')
        self.assertIn('dispatch "oxtbInterfaceSizeApply" to stack "oxtbToolbar"', load)
        self.assertLess(load.index('insert the script of me into back'), load.index('oxtbInterfaceSizeApply'))

    def test_the_tour_chooses_a_size(self):
        tour = read('tools', 'ci', 'ui-tour.livecodescript')
        steps = re.search(r'constant kSteps = "([^"]*)"', tour).group(1).split(',')
        self.assertIn('interface-size', steps)
        self.assertEqual(steps[-2:], ['interface-size', 'preferences-reset'])
        self.assertIn('on tour_interface_size', tour)

    def test_the_engine_checks_are_there(self):
        for name in ('scaled-text.livecodescript', 'interface-size.livecodescript'):
            self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', name)), name)


class ScaledRedraw(unittest.TestCase):
    """A window redrawn in part at a pixelScale other than 1: the part that
    changed is kept in the stack's pixels, and the window is the screen's.
    It was handed to the window as it was, so at 125% a menu item's hilite
    stayed lit and the Inspector kept strips of an old pane, or black
    (LittleNemo, forum p27832, worst on a Raspberry Pi, whose desktop keeps
    a window's pixels). tests/display/scaled-redraw.livecodescript reads
    the window back from the screen; this holds the source to the fix."""

    def setUp(self):
        self.src = code(read('engine', 'src', 'lnxstack.cpp'))
        self.update = cpp_function(self.src, 'void MCStack::view_platform_updatewindow(MCRegionRef p_region)')

    def test_the_changed_part_is_scaled_to_the_screens_pixels(self):
        self.assertIn('t_scale = view_getbackingscale();', self.update)
        self.assertIn('MCGRegionCopyWithTransform((MCGRegionRef)p_region, '
                      'MCGAffineTransformMakeScale(t_scale, t_scale), t_device_region)', self.update)
        self.assertIn('view_device_updatewindow((MCRegionRef)t_device_region);', self.update)
        self.assertIn('MCGRegionDestroy(t_device_region);', self.update)

    def test_at_a_scale_of_1_it_goes_through_as_before(self):
        self.assertRegex(self.update, r'if \(t_scale <= 0 \|\| t_scale == 1\.0 \|\| p_region == nil\)\s*'
                                      r'\{\s*view_device_updatewindow\(p_region\);\s*return;')

    def test_a_region_is_scaled_outwards(self):
        # a part a fraction of a pixel wide on the screen is painted whole
        utils = code(read('libgraphics', 'src', 'utils.cpp'))
        bounds = cpp_function(utils, 'MCGIntegerRectangle MCGRectangleGetBounds(const MCGRectangle &p_rect)')
        self.assertIn('t_left = floor(p_rect.origin.x);', bounds)
        self.assertIn('t_right = ceil(p_rect.origin.x + p_rect.size.width);', bounds)

    def test_the_window_check_is_there_and_runs_in_ci(self):
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'display', 'scaled-redraw.livecodescript')))
        workflow = read('.github', 'workflows', 'build-linux.yml')
        self.assertIn('python3 tools/ci/display_checks.py linux-${{ matrix.arch }}-bin/standalone-community',
                      workflow)
        step = workflow[workflow.index('- name: Engine checks in real windows'):]
        step = step[:step.index('- name:', 10)]
        self.assertIn('xvfb-run', step)
        self.assertNotIn('if:', step)


class StacksKeepTheirSize(unittest.TestCase):
    """Interface size draws OXTB7's windows larger and leaves the stacks
    being made at their real size (LittleNemo, forum p27832: "I need to
    see real dimensions to design a user interface"). The engine has a
    per-stack _oxtbDisplayScale under the scaleFactor, the development
    engine's alone, and the IDE gives a stack being made the inverse of
    the size."""

    def setUp(self):
        self.view = code(read('engine', 'src', 'stackview.cpp'))
        self.dev = code(read('engine', 'src', 'mode_development.cpp'))
        self.lib = read(LIB, 'oxtbtoolbar.livecodescript')

    def test_the_view_draws_at_both_scales(self):
        calc = cpp_function(self.view, 'void MCStack::view_calculate_viewports(')
        self.assertIn('MCGAffineTransformMakeScale(view_get_effective_content_scale(), '
                      'view_get_effective_content_scale())', calc)
        eff = cpp_function(self.view, 'MCGFloat MCStack::view_get_effective_content_scale(void) const')
        self.assertIn('return m_view_content_scale * m_view_display_scale;', eff)
        self.assertIn('m_view_display_scale = 1.0;', self.view)

    def test_a_window_is_its_stacks_rect_to_the_pixel(self):
        # at a display scale the view rect's whole pixels are coarser than
        # the stack's: a 401-wide stack at 125% was 320 view pixels and a
        # 400-pixel window, so the window comes from the stack's own rect at
        # the two scales in one (PR 48's review)
        stack = code(read('engine', 'src', 'lnxstack.cpp'))
        rect = cpp_function(stack, 'MCRectangle MCStack::view_device_rect(')
        self.assertIn('if (view_get_display_scale() == 1.0 || view_getfullscreen())\n\t\treturn t_device;', rect)
        self.assertIn('t_exact = MCLinuxRectToDeviceAt(m_view_adjusted_stack_rect, '
                      't_scale * MCResGetPixelScale());', rect)
        for edge in ('x', 'y', 'width', 'height'):
            self.assertIn('if (p_view_rect . %s == t_expected . %s)\n\t\tt_device . %s = t_exact . %s;'
                          % (edge, edge, edge, edge), rect)
        # the view covers the whole window
        calc = cpp_function(self.view, 'void MCStack::view_calculate_viewports(')
        self.assertIn('if (m_view_display_scale != 1.0)\n\t\t\tt_view_rect = '
                      'MCGRectangleGetIntegerBounds(t_scaled_rect);', calc)
        # and a stack rect that changes changes the window, its view rect or not
        upd = cpp_function(self.view, 'void MCStack::view_update_transform(')
        self.assertRegex(upd, r'm_view_display_scale != 1\.0 && window != nil &&\s+'
                              r'MCU_equal_rect\(t_old_view_rect, m_view_rect\) &&\s+'
                              r'!MCU_equal_rect\(t_old_stack_rect, m_view_adjusted_stack_rect\)\)\s+'
                              r'\{\s+setsizehints\(\);\s+view_setgeom\(m_view_rect\);')

    def test_a_window_read_back_is_the_stacks_rect(self):
        stack = code(read('engine', 'src', 'lnxstack.cpp'))
        back = cpp_function(stack, 'bool MCStack::view_platform_stack_rect_from_device(')
        self.assertIn('if (window == DNULL || view_get_display_scale() == 1.0 || view_getfullscreen())\n\t\treturn false;', back)
        self.assertIn('r_rect = MCLinuxRectToDeviceAt(t_device, 1.0 / '
                      '(view_get_effective_content_scale() * MCResGetPixelScale()));', back)
        conf = cpp_function(self.view, 'void MCStack::view_configure(')
        i = conf.index('if (view_platform_stack_rect_from_device(t_stack_rect))')
        self.assertLess(i, conf.index('MCRectangleGetTransformedBounds(m_view_rect'))
        self.assertIn('m_view_requested_stack_rect = m_view_adjusted_stack_rect = t_stack_rect;', conf)

    def test_its_least_and_greatest_sizes_are_at_its_scale(self):
        # at 150% a minWidth of 400 was a 600-pixel least width for a window
        # 400 wide (PR 48's review)
        stack = code(read('engine', 'src', 'lnxstack.cpp'))
        size = cpp_function(stack, 'uint32_t MCStack::view_device_size(')
        self.assertIn('return MCLinuxWindowSizeToDeviceAt(p_size, view_get_display_scale() * '
                      'MCResGetPixelScale());', size)
        hints = cpp_function(stack, 'void MCStack::setsizehints(')
        self.assertIn('t_minrect = MCRectangleMake(0, 0, view_device_size(minwidth), '
                      'view_device_size(minheight));', hints)
        self.assertIn('t_maxrect = MCRectangleMake(0, 0, view_device_size(maxwidth), '
                      'view_device_size(maxheight));', hints)
        self.assertIn('t_device_rect = view_device_rect(view_getrect());', hints)
        lnx = code(read('engine', 'src', 'lnxdclnx.cpp'))
        self.assertIn('if (MCLinuxScaledWindows() || t_stack->view_get_display_scale() != 1.0)', lnx)
        self.assertIn('t_geom.min_width = t_stack->view_device_size(t_stack->getminwidth());', lnx)
        # at a display scale of 1, the pixelScale's alone, as before
        dc = code(read('engine', 'src', 'lnxdc.cpp'))
        self.assertIn('return MCLinuxWindowSizeToDeviceAt(p_size, MCResGetPixelScale());',
                      cpp_function(dc, 'uint32_t MCLinuxWindowSizeToDevice('))
        # and the tour sees it on the screen: a window to the pixel, and its least size
        tour = read('tools', 'ci', 'ui-tour.livecodescript')
        self.assertIn('put tourWindowSizes(kSample, tBase, 0) after tProblems', tour)
        self.assertIn('put tourMinSize(kSample) into tMin', tour)

    def test_the_scale_factor_reads_and_sets_its_own(self):
        ifc = code(read('engine', 'src', 'exec-interface-stack.cpp'))
        self.assertIn('r_scale = view_get_content_scale();',
                      cpp_function(ifc, 'void MCStack::GetScaleFactor('))

    def test_the_property_is_the_development_engines_alone(self):
        lex = read('engine', 'src', 'lextable.cpp')
        i = lex.index('{"_oxtbdisplayscale", TT_PROPERTY, P_OXTB_DISPLAY_SCALE}')
        self.assertLess(lex.rindex('#ifdef MODE_DEVELOPMENT', 0, i), i)
        self.assertGreater(lex.index('#endif', i), i)
        self.assertIn('DEFINE_RW_OBJ_PROPERTY(P_OXTB_DISPLAY_SCALE, Double, MCStack, OxtbDisplayScale)', self.dev)
        self.assertIn('view_set_display_scale(p_value);',
                      cpp_function(self.dev, 'void MCStack::SetOxtbDisplayScale('))
        # nothing saves it
        for name in ('stack3.cpp', 'stack2.cpp', 'stack.cpp'):
            self.assertNotIn('m_view_display_scale', code(read('engine', 'src', name)), name)

    def test_an_older_engine_never_gets_a_custom_property(self):
        keeps = handler(self.lib, 'oxtbInterfaceKeepsStacks')
        self.assertIn('the _oxtbDisplayScale of me', keeps)
        scale = handler(self.lib, 'oxtbInterfaceStackScale')
        self.assertIn('not oxtbInterfaceKeepsStacks()', scale)
        self.assertLess(scale.index('oxtbInterfaceKeepsStacks()'), scale.index('set the _oxtbDisplayScale'))
        # set only in oxtbInterfaceStackScale
        self.assertEqual(script_code(self.lib).count('set the _oxtbDisplayScale'), 1)

    def test_a_stack_being_made_gets_the_inverse(self):
        scale = handler(self.lib, 'oxtbInterfaceStackScale')
        self.assertIn('put 100 / oxtbInterfaceSize() into tScale', scale)
        self.assertIn('if oxtbInterfaceIdeStack(pStack) then', scale)

    def test_each_stack_as_it_opens_and_each_open_one_when_a_size_is_chosen(self):
        front = read(LIB, 'revfrontscriptlibrary.livecodescript')
        self.assertIn('dispatch "oxtbInterfaceStackScale" to stack "oxtbToolbar" with the long id of the target',
                      handler(front, 'preOpenStack'))
        apply_ = handler(self.lib, 'oxtbInterfaceSizeApply')
        self.assertLess(apply_.index('oxtbInterfaceStackScale the long id of stack tStack'),
                        apply_.index('set the pixelScale to tScale'))


class WindowsOnTheScreen(unittest.TestCase):
    """At 125% a 1280 by 800 screen holds 983 by 615 of OXTB7's pixels, so
    an Inspector, a Script Editor or the Message Box opened after the size
    was chosen opened partly off it. While the size is not 100%, each of
    OXTB7's windows is moved (and, if it can be, made smaller) onto the
    screen as it opens. At 100% nothing runs."""

    def setUp(self):
        self.lib = read(LIB, 'oxtbtoolbar.livecodescript')

    def test_it_runs_only_at_another_size(self):
        watch = handler(self.lib, 'oxtbInterfaceFitWatch')
        self.assertIn('if not oxtbInterfaceSizable() or oxtbInterfaceSize() is 100 then', watch)
        self.assertLess(watch.index('oxtbInterfaceSize() is 100'), watch.index('oxtbInterfaceKeepOn'))
        apply_ = handler(self.lib, 'oxtbInterfaceSizeApply')
        self.assertIn('if oxtbInterfaceSize() is not 100 then oxtbInterfaceFitWatchLater', apply_)

    def test_only_oxtb7s_open_windows_that_are_new_or_resized(self):
        watch = handler(self.lib, 'oxtbInterfaceFitWatch')
        self.assertIn('if not oxtbInterfaceIdeStack(tStack) then next repeat', watch)
        self.assertIn('if the mode of tStack < 1 or the mode of tStack > 5 then next repeat', watch)
        # a window the user only moved is left where it is
        self.assertIn('if item 3 of tRect - item 1 of tRect is item 3 of tSeen - item 1 of tSeen and', watch)

    def test_nothing_is_resized_at_100_percent(self):
        keep = handler(self.lib, 'oxtbInterfaceKeepOn')
        self.assertIn('if oxtbInterfaceSize() is not 100 and the resizable of pStack then', keep)
        self.assertLess(keep.index('oxtbInterfaceSize() is not 100'), keep.index('set the width of pStack'))

    def test_the_ide_test_and_the_tour_look(self):
        ide = read('tests', 'ide', 'interface-size.livecodescript')
        self.assertIn('checkWindowsFitTheScreen tLib, true', ide)
        self.assertIn('checkWindowsFitTheScreen tLib, false', ide)
        tour = read('tools', 'ci', 'ui-tour.livecodescript')
        self.assertIn('put $OXTB7_TOUR_SIZE into sSize', tour)
        self.assertIn('if sSize is not empty then tourScreenShot pStack, tFile', tour)
        runner = read('tools', 'ci', 'ui_tour.py')
        self.assertIn("OXTB7_TOUR_SIZE=str(size or '')", runner)
        self.assertIn("parser.add_argument('--interface-size', type=int, choices=(125, 150, 175, 200))", runner)


if __name__ == '__main__':
    unittest.main()
