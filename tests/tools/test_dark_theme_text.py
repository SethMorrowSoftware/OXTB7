"""Selected words and disabled labels that read in a dark desktop theme.

LiveCode 7.1.4 draws the selected words of a field, off the Mac, in the
field's background colour on its hilite colour (engine/src/block.cpp,
MCBlock::draw). A light GTK theme gives white-ish words on blue; a dark
one gives a dark background and a dark hilite, and every list's selected
line (the IDE's Preferences, Application Browser, Standalone Settings,
the Script Editor's handler list, and any stack's own list) was dark words
on a dark bar. OXTB7 draws them white when both colours are the theme's
own and both are dark. A colour an object sets, and every light theme,
draws as before.

A disabled button's label on Linux was etched as on a light theme, a white
copy of its words a pixel down and right of them, which in a dark theme
made it brighter than an enabled label (engine/src/buttondraw.cpp). With a
dark GTK theme it is dimmed instead, as lookAndFeel "Dark" and GTK menus
already draw one.

The engine-run check is the screenshot tour's READ line
(tools/ci/ui-tour.livecodescript, tourReadCheck), which reads the selected
line of every list the tour pictures, in light and in dark.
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


class SelectedWords(unittest.TestCase):
    def setUp(self):
        self.src = code(read('engine', 'src', 'block.cpp'))

    def test_white_words_only_where_both_colours_are_dark(self):
        self.assertIn('else if (MCBlockSelectionIsDarkOnDark(f, dc)) dc->setforeground(dc->getwhite()); '
                      'else f->setforeground(dc, DI_BACK, False, True);', self.src)

    def test_only_the_themes_own_colours(self):
        # a field, card or stack that sets a backgroundColor or hiliteColor
        # gets its selected words as before
        check = body(self.src, 'static bool MCBlockSelectionIsDarkOnDark(')
        self.assertIn('getforecolor(DI_BACK, False, True,', check)
        self.assertIn('getforecolor(DI_HILITE, False, True,', check)
        self.assertIn('if (!MCBlockColorsAreSame(t_back, MCscreen -> background_pixel) '
                      '|| !MCBlockColorsAreSame(t_hilite, MChilitecolor)) return false;', check)
        self.assertIn('return MCBlockColorIsDark(t_back) && MCBlockColorIsDark(t_hilite);', check)

    def test_dark_is_under_half_luma(self):
        check = body(self.src, 'static bool MCBlockColorIsDark(')
        self.assertIn('299 * (uint32_t)p_color . red + 587 * (uint32_t)p_color . green '
                      '+ 114 * (uint32_t)p_color . blue < 1000 * 0x8000U', check)

    def test_luma_splits_the_themes_the_tour_uses(self):
        # what the engine's test computes, for the colours of a light GTK
        # theme and of tools/ci/ide_smoke.py's dark one (16 bit channels)
        def dark(rgb):
            r, g, b = (c * 257 for c in rgb)
            return 299 * r + 587 * g + 114 * b < 1000 * 0x8000
        self.assertFalse(dark((220, 218, 213)))   # light window background
        self.assertTrue(dark((75, 105, 131)))     # light theme's hilite: dark,
        # but its background is not, so its words draw as before
        self.assertTrue(dark((0x2b, 0x2b, 0x2b)))  # dark theme's background
        self.assertTrue(dark((0x35, 0x5a, 0x8c)))  # dark theme's hilite


class DisabledLabels(unittest.TestCase):
    def setUp(self):
        self.src = code(read('engine', 'src', 'buttondraw.cpp'))

    def test_dark_only_with_gtk(self):
        check = body(self.src, 'static bool MCButtonGtkThemeIsDark(')
        self.assertIn('if (!IsNativeGTK()) return false;', check)
        self.assertIn('MCscreen -> background_pixel', check)
        self.assertIn('< 1000 * 0x8000U', check)

    def test_a_dark_theme_dims_and_does_not_etch(self):
        self.assertIn('else if (MClook == LF_DARK || MCButtonGtkThemeIsDark())', self.src)
        self.assertIn('|| MClook == LF_DARK || t_gtk_dark)) dc->setopacity(77);', self.src)
        self.assertIn('&& !(IsNativeGTK() && (style == F_MENU || menucontrol != MENUCONTROL_NONE)) '
                      '&& !t_gtk_dark) { drawlabel(dc, sx + 1 + loff, sy + 1 + loff,', self.src)
        self.assertIn('if (flags & F_DISABLED && MClook == LF_WIN95 && !t_gtk_dark || t_themed_menu)', self.src)

    def test_a_light_theme_still_etches(self):
        # the etched copy is still drawn with the theme's top colour
        self.assertIn('setforeground(dc, DI_TOP, False);', self.src)


if __name__ == '__main__':
    unittest.main()
