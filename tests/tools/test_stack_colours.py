"""A stack's own colours, as a standalone and in a dark desktop.

OXT Lite 7 added a script that a standalone runs on its first stack
before preOpenStack (engine/src/mode_standalone.cpp,
MCStandaloneApplyAppearance). It set the stack's foregroundColor and
backgroundColor whatever the stack had set: on a light desktop black words
and no background, on a dark one white words and a dark grey background
(none on Linux). A stack built with its own colours lost them as a
standalone, on every desktop; LiveCode 7.1.4 set none. OXTB7 sets a dark
background only where the stack has none (macOS and Windows, as before),
and never a colour for its words; the lookAndFeel is set as before.

In a dark desktop the words a stack leaves uncoloured were drawn white
whatever they were drawn on: the IDE's Home stack's white, which every
stack inherits, the standalone's stack colour, or the Dark look's. A stack
with a white card showed white words on white. OXTB7 draws such words and
lines black where the stack itself paints a light background under them
(an opaque field's or button's own fill, an opaque group's, or the
card's), and white otherwise, as before (engine/src/object.cpp,
MCObjectGetDarkTextColor). A colour any object of the stack sets is used as
before, and a light desktop draws everything as LiveCode 7.1.4 did.

But a button's words on a face a dark GTK theme draws (a standard
button's the stack leaves unfilled, an option menu's, a bordered
pulldown's, a tabbed panel's tabs: MCObjectIsOnDarkThemeFace) are on that
dark face, not on the light background the stack paints: they are never
drawn black for it, and a dark colour an owner sets (the Mobile Template
sample's stack sets black) gives way to the theme's light words, the IDE
Home stack's colour or white. Its colours, as scripts read them, are as
the stack set them; a colour the button sets itself is used as before.

A button whose face the theme does not draw (a flat rectangle, a
shadowed or a borderless one: MCObjectButtonFaceIsTheme) is filled with
the colour it inherits, so its uncoloured words are black on a light one
too: Navigator's flat Close button showed white words on white.

The engine-run checks: tests/ide/standalone-colours.livecodescript builds
five stacks into Linux standalones with the package's own standalone engine
and starts each on a light and on a dark desktop; the screenshot tour's
user-stacks step and its INK line (tools/ci/ui-tour.livecodescript,
tourInkCheck) read the words of every control it pictures in the IDE, in
light and in dark.
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding='utf-8') as f:
        return f.read()


def code(text):
    """C++ without its comments, its blanks made one space"""
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    text = re.sub(r'//[^\n]*', '', text)
    return re.sub(r'\s+', ' ', text)


def body(src, signature):
    """the body of the function whose definition starts with signature"""
    start = src.index(signature)
    i = src.index('{', start)
    depth = 0
    for j in range(i, len(src)):
        if src[j] == '{':
            depth += 1
        elif src[j] == '}':
            depth -= 1
            if depth == 0:
                return src[i:j + 1]
    raise AssertionError('no end to ' + signature)


def appearance_script():
    """the lines of the script a standalone runs on its first stack"""
    src = read('engine', 'src', 'mode_standalone.cpp')
    start = src.index('static void MCStandaloneApplyAppearance(')
    script = src[start:src.index('&t_script))', start)]
    return [s.encode().decode('unicode_escape').rstrip('\n')
            for s in re.findall(r'^\s*"((?:[^"\\]|\\.)*)"', script, re.M)]


class StandaloneColours(unittest.TestCase):
    def setUp(self):
        self.lines = appearance_script()
        self.script = '\n'.join(self.lines)

    def test_no_colour_for_the_words(self):
        self.assertNotIn('foregroundColor', self.script)

    def test_a_dark_background_only_where_the_stack_has_none(self):
        guard = ('if the backgroundColor of this stack is empty and '
                 'the backgroundPattern of this stack is empty then')
        self.assertIn(guard, [line.strip() for line in self.lines])
        sets = [line.strip() for line in self.lines if 'set the backgroundColor' in line]
        self.assertEqual(sets, [
            'if the platform contains "mac" then set the backgroundColor of this stack to "56,56,56"',
            'if the platform contains "win" then set the backgroundColor of this stack to "30,30,30"'])
        # both inside the guard, which is inside the dark branch
        start = self.script.index(guard)
        end = self.script.index('end if', start)
        for line in sets:
            self.assertTrue(start < self.script.index(line) < end, line)
        self.assertLess(self.script.index('if tTheme contains "dark" then'), start)

    def test_the_background_is_never_emptied(self):
        self.assertNotIn('backgroundColor of this stack to ""', self.script)

    def test_the_look_is_set_as_before(self):
        self.assertIn('if the platform contains "mac" or the platform contains "win" '
                      'then set the lookAndFeel to "Dark"', self.script)
        light = self.script[self.script.index('if tTheme contains "light" then'):]
        self.assertEqual([line.strip() for line in light.split('\n')],
                         ['if tTheme contains "light" then',
                          'set the lookAndFeel to "Appearance Manager"',
                          'end if'])


class DarkWords(unittest.TestCase):
    def setUp(self):
        self.src = code(read('engine', 'src', 'object.cpp'))
        self.check = body(self.src, 'static bool MCObjectGetDarkTextColor(')
        self.light = body(self.src, 'static bool MCObjectIsOnLight(')

    def test_only_in_a_dark_desktop_and_only_for_the_words(self):
        forecolor = body(self.src, 'Boolean MCObject::getforecolor(')
        self.assertTrue(forecolor.startswith(
            '{ uint2 i; if (MCappearancedark && di == DI_FORE && o == this && dc -> getdepth() > 1 '
            '&& MCObjectGetDarkTextColor(this, c, dc)) return True;'), forecolor[:200])

    def test_a_colour_the_object_sets_is_used(self):
        self.assertIn('if (p_object -> getcindex(DI_FORE, i) || p_object -> getpindex(DI_FORE, i) '
                      '|| p_object -> getflag(F_DISABLED)) return false;', self.check)

    def test_a_colour_its_owners_set_is_used(self):
        # and the grey a disabled group gives an enabled control in it
        # (getforecolor's walk up its owners); the Dark look takes only
        # the object's own, OXT Lite 7's way, kept
        self.assertIn('if (MClook != LF_DARK) for (MCObject *t_owner = p_object -> getparent(); '
                      't_owner != nil && t_owner != MCdispatcher && t_owner != t_home; '
                      't_owner = t_owner -> getparent()) if (t_owner -> getcindex(DI_FORE, i) '
                      '|| t_owner -> getpindex(DI_FORE, i) || t_owner -> getflag(F_DISABLED)) {', self.check)
        # used, but for a dark colour on a face a dark theme draws
        owner = self.check[self.check.index('t_owner -> getflag(F_DISABLED)) {'):]
        self.assertTrue(owner.split('} return false; }', 1)[1].lstrip().startswith(
            'if (!MCObjectIsOnDarkThemeFace(p_object) && MCObjectIsOnLight(p_object, dc))'), owner[:600])
        # the walk it stands in for
        forecolor = body(self.src, 'Boolean MCObject::getforecolor(')
        self.assertIn('if (di == DI_FORE && flags & F_DISABLED) { c = dc->getgray(); return True; }', forecolor)

    def test_black_on_light_and_white_as_before(self):
        # (never on a face a dark theme draws, light as the stack is)
        self.assertIn('if (!MCObjectIsOnDarkThemeFace(p_object) && MCObjectIsOnLight(p_object, dc)) '
                      '{ r_color = dc -> getblack(); return true; }', self.check)
        # the IDE's Home stack's white, or in a standalone the white OXT
        # Lite 7 set as the stack's colour
        self.assertTrue(self.check.endswith(
            'if (t_home != nil) return false; r_color = dc -> getwhite(); return true; }'), self.check[-120:])

    def test_the_ides_home_stack_is_not_the_stacks(self):
        home = body(self.src, 'static MCObject *MCObjectDarkHome(')
        self.assertIn('return MCModeCanLoadHome() ? MCdispatcher -> gethome() : nil;', home)

    def test_what_the_words_are_drawn_on(self):
        # an opaque field's own fill; a button's, with its own colour or
        # on a face the theme does not draw (a menu's and a standard
        # button's the theme draws otherwise: FlatFaces)
        self.assertIn('if (p_object -> gettype() == CT_FIELD) { if (p_object -> getflag(F_OPAQUE)) '
                      't_painter = p_object; }', self.light)
        self.assertIn('if (t_style != F_CHECK && t_style != F_RADIO && p_object -> getflag(F_OPAQUE)) '
                      '{ if (!p_object -> getcindex(DI_BACK, i) && (t_style == F_MENU '
                      '|| MCObjectButtonFaceIsTheme(p_object))) return false; t_painter = p_object; }',
                      self.light)
        # or the first owner that paints: an opaque group or the card (a
        # group that is not opaque paints none, whatever its colour: the
        # Dictionary's list, light grey, is on a dark field)
        self.assertIn('if (t_owner -> gettype() == CT_GROUP && !t_owner -> getflag(F_OPAQUE)) continue; '
                      'if (t_owner -> gettype() == CT_GROUP || t_owner -> gettype() == CT_CARD) '
                      't_painter = t_owner; break;', self.light)
        self.assertIn('if (t_painter == nil) return false;', self.light)

    def test_not_through_an_ink_or_a_blend(self):
        self.assertIn('if (t_object -> getink() != GXcopy || t_object -> getopacity() != 255) return false; '
                      'if (t_object == t_painter) break;', self.light)

    def test_a_colour_the_stack_sets_not_the_themes(self):
        self.assertIn('if (t_owner -> getpindex(DI_BACK, i)) return false;', self.light)
        self.assertIn('if (t_owner -> getcindex(DI_BACK, i))', self.light)
        self.assertIn('uint32_t t_luma = (299 * (uint32_t)t_back . red + 587 * (uint32_t)t_back . green '
                      '+ 114 * (uint32_t)t_back . blue) / 1000; return t_luma >= 0x8000;', self.light)
        self.assertTrue(self.light.endswith('return false; }'))

    def test_luma_splits_the_colours_the_tour_uses(self):
        def light(rgb):
            r, g, b = (c * 257 for c in rgb)
            return (299 * r + 587 * g + 114 * b) // 1000 >= 0x8000
        self.assertTrue(light((255, 255, 255)))    # the tour's white stack
        self.assertTrue(light((0xe3, 0xe2, 0xe2)))  # the Dictionary's list group
        self.assertFalse(light((200, 30, 30)))     # the tour's red stack
        self.assertFalse(light((56, 56, 56)))      # macOS's dark stack
        self.assertFalse(light((0x2b, 0x2b, 0x2b)))  # the dark GTK theme's


class DarkThemeFaces(unittest.TestCase):
    """A button's words on a face a dark GTK theme draws"""

    def setUp(self):
        self.src = code(read('engine', 'src', 'object.cpp'))
        self.check = body(self.src, 'static bool MCObjectGetDarkTextColor(')
        self.face = body(self.src, 'static bool MCObjectIsOnDarkThemeFace(')
        self.dark = body(self.src, 'static bool MCObjectSetsDarkWords(')

    def test_only_buttons_and_only_a_dark_gtk_theme(self):
        # Windows' and macOS's themes keep their faces light
        self.assertIn('if (p_object -> gettype() != CT_BUTTON || !IsNativeGTK()) return false;', self.face)
        self.assertIn('const MCColor& t_back = MCscreen -> background_pixel; '
                      'if (299 * (uint32_t)t_back . red + 587 * (uint32_t)t_back . green '
                      '+ 114 * (uint32_t)t_back . blue >= 1000 * 0x8000U) return false;', self.face)
        # the same test buttondraw.cpp makes
        draw = code(read('engine', 'src', 'buttondraw.cpp'))
        self.assertIn('return 299 * (uint32_t)t_back . red + 587 * (uint32_t)t_back . green '
                      '+ 114 * (uint32_t)t_back . blue < 1000 * 0x8000U;', draw)

    def test_the_faces_the_theme_draws(self):
        # a standard button's, as button.h's standardbtn() and noback
        self.assertIn('case F_STANDARD: case F_RECTANGLE: if (!(t_flags & F_3D) || (t_flags & F_AUTO_ARM) '
                      '|| !(t_flags & F_SHOW_BORDER) || (t_flags & F_SHADOW) || !(t_flags & F_OPAQUE)) '
                      'return false; if (p_object -> getcindex(DI_BACK, i) || p_object -> getpindex(DI_BACK, i)) '
                      'return false;', self.face)
        header = code(read('engine', 'src', 'button.h'))
        for flag in ('flags & F_3D', '!(flags & F_AUTO_ARM)', 'flags & F_SHOW_BORDER', '!(flags & F_SHADOW)',
                     'flags & F_OPAQUE'):
            self.assertIn(flag, header[header.index('#define standardbtn()'):][:700], flag)
        # an option menu's, a bordered pulldown's, a tabbed panel's tabs
        self.assertIn('case WM_OPTION: return MCcurtheme -> iswidgetsupported(WTHEME_TYPE_OPTIONBUTTON) == True;',
                      self.face)
        self.assertIn('case WM_PULLDOWN: return (t_flags & F_SHOW_BORDER) != 0 '
                      '&& MCcurtheme -> iswidgetsupported(WTHEME_TYPE_PULLDOWN) == True;', self.face)
        self.assertIn('case WM_TOP_LEVEL: return MCcurtheme -> iswidgetsupported(WTHEME_TYPE_TAB) == True;',
                      self.face)
        # not a check box's or a radio button's: their words are on the card
        self.assertNotIn('F_CHECK', self.face)
        self.assertNotIn('F_RADIO', self.face)

    def test_a_dark_colour_an_owner_sets_gives_way_there(self):
        self.assertIn('if (!t_owner -> getflag(F_DISABLED) && MCObjectIsOnDarkThemeFace(p_object) '
                      '&& MCObjectSetsDarkWords(t_owner, dc)) {', self.check)
        # the IDE's Home stack's colour, or white
        self.assertIn('if (t_home != nil && t_home -> getcindex(DI_FORE, i) && t_home -> getforecolor(DI_FORE, '
                      'False, False, r_color, t_pattern, x, y, dc, t_home) && t_pattern == nil) return true; '
                      'r_color = dc -> getwhite(); return true; }', self.check)
        # a colour the button sets itself comes first, as before
        self.assertLess(self.check.index('if (p_object -> getcindex(DI_FORE, i) || p_object -> getpindex(DI_FORE, i) '
                                         '|| p_object -> getflag(F_DISABLED)) return false;'),
                        self.check.index('MCObjectIsOnDarkThemeFace'))

    def test_a_dark_colour_is_one_under_half_luma(self):
        self.assertIn('if (!p_owner -> getcindex(DI_FORE, i)) return false;', self.dark)
        self.assertIn('if (!p_owner -> getforecolor(DI_FORE, False, False, t_colour, t_pattern, x, y, dc, p_owner) '
                      '|| t_pattern != nil) return false;', self.dark)
        self.assertIn('return 299 * (uint32_t)t_colour . red + 587 * (uint32_t)t_colour . green '
                      '+ 114 * (uint32_t)t_colour . blue < 1000 * 0x8000U;', self.dark)

        def dark(rgb):
            r, g, b = (c * 257 for c in rgb)
            return 299 * r + 587 * g + 114 * b < 1000 * 0x8000
        self.assertTrue(dark((0, 0, 0)))          # the Mobile Template's black
        self.assertFalse(dark((255, 255, 0)))     # the tour's yellow words
        self.assertFalse(dark((230, 230, 230)))   # a light grey


class FlatFaces(unittest.TestCase):
    """A button whose face the theme does not draw is filled with the
    colour it inherits (buttondraw.cpp), so its uncoloured words are on
    that: Navigator's flat Close button showed white words on its stack's
    white in a dark desktop"""

    def setUp(self):
        self.src = code(read('engine', 'src', 'object.cpp'))
        self.theme = body(self.src, 'static bool MCObjectButtonFaceIsTheme(')
        self.light = body(self.src, 'static bool MCObjectIsOnLight(')

    def test_the_theme_draws_a_standard_buttons_face(self):
        # button.h's standardbtn(), which buttondraw.cpp's noback leaves to
        # the theme
        self.assertIn('if (!(IsMacEmulatedLF() || MCcurtheme != NULL)) return false;', self.theme)
        self.assertIn('if (!(t_flags & F_3D) || (t_flags & F_AUTO_ARM) || !(t_flags & F_SHOW_BORDER) '
                      '|| (t_flags & F_SHADOW) || !(t_flags & F_OPAQUE)) return false;', self.theme)
        self.assertIn('if (t_style == F_STANDARD) return IsMacEmulatedLF() '
                      '|| MCcurtheme -> iswidgetsupported(WTHEME_TYPE_PUSHBUTTON) == True;', self.theme)
        self.assertIn('if (t_style == F_RECTANGLE) return MCcurtheme != NULL '
                      '&& MCcurtheme -> iswidgetsupported(WTHEME_TYPE_BEVELBUTTON) == True;', self.theme)
        self.assertTrue(self.theme.endswith('return false; }'), self.theme[-60:])
        header = code(read('engine', 'src', 'button.h'))
        macro = header[header.index('#define standardbtn()'):][:700]
        for part in ('(IsMacEmulatedLF() || MCcurtheme!=NULL)', 'WTHEME_TYPE_PUSHBUTTON', 'WTHEME_TYPE_BEVELBUTTON'):
            self.assertIn(part, macro, part)
        draw = code(read('engine', 'src', 'buttondraw.cpp'))
        self.assertIn('Boolean noback = isstdbtn && !getcindex(DI_BACK, i) && !getpindex(DI_BACK,i);', draw)

    def test_other_faces_are_filled_with_the_inherited_colour(self):
        # the painter is the button, and its colour is the first an owner
        # sets, as setforeground(DI_BACK) finds it
        self.assertIn('t_painter = p_object; } }', self.light)
        self.assertIn('for (MCObject *t_owner = t_painter; t_owner != nil && t_owner != MCdispatcher '
                      '&& t_owner != t_home; t_owner = t_owner -> getparent())', self.light)

    def test_the_engine_run_has_a_flat_button(self):
        test = read('tests', 'ide', 'standalone-colours.livecodescript')
        self.assertIn('buildStandalone "OxtbFlat", "255,255,255", empty, tEngine, "flat"', test)
        self.assertIn('set the threeD of button "Words" to false', test)
        self.assertIn('set the opaque of button "Words" to true', test)
        self.assertIn('the flat button\'s words stand out from the white it is filled with', test)


class EngineRunTest(unittest.TestCase):
    def setUp(self):
        self.test = read('tests', 'ide', 'standalone-colours.livecodescript')

    def test_a_real_standalone_on_both_desktops(self):
        self.assertIn('_internal deploy linux tDeploy', self.test)
        self.assertIn('/Runtime/Linux', self.test)
        self.assertIn('repeat for each item tLook in "light,dark"', self.test)
        self.assertIn('buildStandalone "OxtbRed", "200,30,30", "255,255,0", tEngine, "field"', self.test)
        self.assertIn('buildStandalone "OxtbWhite", "255,255,255", empty, tEngine, "field"', self.test)
        # black words on a standard button's and an option menu's faces
        self.assertIn('buildStandalone "OxtbButton", "251,249,244", "0,0,0", tEngine, "button"', self.test)
        self.assertIn('buildStandalone "OxtbMenu", "251,249,244", "0,0,0", tEngine, "menu"', self.test)
        self.assertIn('repeat for each item tKind in "Button,Menu"', self.test)
        self.assertIn('set the menuMode of button "Words" to "option"', self.test)
        # a dark desktop is the GTK 2 theme the engine draws with, which it
        # asks first (engine/src/sysspec.cpp), and gsettings
        self.assertIn('GTK2_RC_FILES=', self.test)
        self.assertIn('bg[NORMAL] =" && quote & "#2b2b2b"', self.test)
        self.assertIn('"\'prefer-" & pLook & "\'"', self.test)
        self.assertIn('line 4 of tReport > 90', self.test)


class AppearanceIsKnown(unittest.TestCase):
    def test_the_systemappearance_says_whether_the_desktop_is_dark(self):
        for name in ('exec-engine.cpp', 'property.cpp'):
            src = code(read('engine', 'src', name))
            self.assertIn('extern bool MCappearancedark;', src, name)
            self.assertRegex(src, r'MCappearancedark = MCStringIsEqualToCString\((r|t)_appearance, "dark", '
                             r'kMCStringOptionCompareCaseless\);', name)
        self.assertIn('bool MCappearancedark = false;', code(read('engine', 'src', 'globals.cpp')))


if __name__ == '__main__':
    unittest.main()
