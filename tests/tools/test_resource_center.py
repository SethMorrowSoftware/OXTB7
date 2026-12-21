"""The Dictionary's and the Resource Center's names, OXTB7's own.

The Dictionary was titled "the IDE Dictionary" and the toolbar's button
called it "LiveCode Dictionary"; the Resource Center was "LiveCode
Resource Center", with LiveCode's logo and green, and OXT Lite 7's Help
menu had left it out. tools/branding/patch_stacks.py changes the stacks,
tools/branding/draw_branding.py draws the Resource Center's banner and
footer, and tests/ide/resource-center.livecodescript lays them out with
the engine.
"""
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOLSET = os.path.join(ROOT, 'ide', 'Tools', 'Toolset')
PALETTES = os.path.join(TOOLSET, 'palettes')
SKIN = os.path.join(TOOLSET, 'resources', 'community', 'ideSkin')
LIBRARY = os.path.join(TOOLSET, 'libraries', 'oxtbhelp.livecodescript')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'branding'))
import ico  # noqa: E402

LIVECODE_GREEN = (173, 208, 54)


def read(*parts):
    with open(os.path.join(*parts), 'rb') as f:
        return f.read()


def pixels(name):
    return ico.png_rgba(read(SKIN, name))


def near(rgb, colour, by=40):
    return sum(abs(a - b) for a, b in zip(rgb, colour)) < by


class TheDictionary(unittest.TestCase):

    def test_its_title_is_oxtb7s(self):
        data = read(PALETTES, 'revdictionary.rev')
        self.assertIn(b'\n   set the title of me to "OXTB7 Dictionary"\n', data)

    def test_the_toolbar_names_it(self):
        data = read(PALETTES, 'revmenubar.rev')
        self.assertIn(b'Opens the OXTB7 Dictionary', data)
        self.assertFalse(b'Launch LiveCode Dictionary' in data)

    def test_no_stack_calls_set_stack_theme(self):
        # a handler no library of OXT Lite 7 or OXTB7 has (OXT Lite 7 left
        # its theme library out); the Start Center's call stopped it opening
        for dirpath, _, files in os.walk(TOOLSET):
            for name in files:
                self.assertFalse(re.search(rb'(?m)^\s*setStackTheme\b', read(dirpath, name)), name)


class TheResourceCenter(unittest.TestCase):

    def test_the_help_menu_opens_it(self):
        text = read(LIBRARY).decode('utf-8')
        self.assertIn('   put "Resource Center/|Resource Center" & return after tMenu\n', text)
        self.assertIn('      case "Resource Center"\n         return "command" & tab & "revIDEShowResourceCenter"\n',
                      text)

    def test_its_title_is_oxtb7s(self):
        data = read(PALETTES, 'revresourcecenter.rev')
        self.assertIn(b'\n   set the title of me to "OXTB7 Resource Center"\n', data)
        self.assertFalse(b'set the title of me to the title of me' in data)

    def test_its_title_picture_goes_to_the_top_right(self):
        data = read(PALETTES, 'revresourcecenter.rev')
        self.assertIn(b'set the topRight of image "topTitle" of group id 2127 to the width of this stack-10,0', data)
        self.assertFalse(re.search(rb'set the topRight of image "footer"', data))

    def test_its_banner_and_footer_are_whole(self):
        # updateHeaderFooter sizes each to its picture and shows the left of it
        for name in ('resource-center-top.png', 'resource-center-bottom.png'):
            w, h, rows = pixels(name)
            self.assertEqual((w, h), (2000, 50), name)
            self.assertTrue(all(row[i] == 255 for row in rows for i in range(3, len(row), 4)), name)

    def test_its_banner_is_oxtb7s_logo_on_white(self):
        w, h, rows = pixels('resource-center-top.png')
        left = [tuple(row[4 * x:4 * x + 3]) for row in rows[:48] for x in range(200)]
        self.assertGreater(sum(1 for p in left if near(p, (255, 119, 0), 90)), 100)
        self.assertFalse(any(near(p, LIVECODE_GREEN) for p in left))
        self.assertEqual(tuple(rows[25][4 * 1000:4 * 1000 + 3]), (255, 255, 255))
        self.assertEqual(tuple(rows[49][4 * 1000:4 * 1000 + 3]), (190, 190, 190))

    def test_its_footer_is_no_longer_livecodes_green(self):
        w, h, rows = pixels('resource-center-bottom.png')
        for y in range(h):
            r, g, b = rows[y][4 * 1000:4 * 1000 + 3]
            self.assertLessEqual(max(r, g, b) - min(r, g, b), 40, y)


if __name__ == '__main__':
    unittest.main()
