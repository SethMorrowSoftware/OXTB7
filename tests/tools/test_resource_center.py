"""The Dictionary's and the Resource Center's names, OXTB7's own.

The Dictionary was titled "the IDE Dictionary" and the toolbar's button
called it "LiveCode Dictionary"; the Resource Center was "LiveCode
Resource Center", with LiveCode's logo and green, and OXT Lite 7's Help
menu had left it out. tools/branding/patch_stacks.py changes the stacks,
tools/branding/draw_branding.py draws the Resource Center's banner and
footer, and tests/ide/resource-center.livecodescript lays them out with
the engine.

Its Tutorials' and Sample Projects' pages offered their stacks as
downloads from RunRev's servers, which are gone; the stacks that come
with OXTB7 open from Resources, and a page with no file offers none. Its
pages, the sample scripts' and the Tutorials', name OXTB7, the engine or
RunRev where they named Revolution and Transcript (the engine test
checks each page's words; this one, that each phrase can be reached),
and their words keep clear of the page's scroll bar.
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
RESOURCES = os.path.join(ROOT, 'ide', 'Tools', 'Resources')
SCRIPTS = os.path.join(ROOT, 'tools', 'branding', 'scripts')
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


class ItsStacks(unittest.TestCase):

    def test_the_stacks_that_come_with_oxtb7_are_there(self):
        text = read(LIBRARY).decode('utf-8')
        found = re.findall(r'put "([a-z_]+\.rev)" & tab & "([^"]+)" & return after tStacks|'
                           r'put "([a-z_]+\.rev)" & tab & "([^"]+)" after tStacks', text)
        pairs = [(a or c, b or d) for a, b, c, d in found]
        self.assertEqual(len(pairs), 6)
        for tag, path in pairs:
            self.assertTrue(os.path.isfile(os.path.join(RESOURCES, *path.split('/'))), path)

    def test_its_handlers_are_oxtb7s(self):
        # actionUpdate, resourceAvailable and resourceLaunch ask OXTB7's
        # library; nothing else in the stack calls resourceDownload but the
        # Actions group's mouseUp, for a resource that is not available,
        # which a page no longer offers
        data = read(PALETTES, 'revresourcecenter.rev')
        for name in ('rc-action-update', 'rc-available', 'rc-launch'):
            old = read(SCRIPTS, name + '.old.txt').replace(b'\r\n', b'\n')
            new = read(SCRIPTS, name + '.new.txt').replace(b'\r\n', b'\n')
            self.assertNotIn(old, data, name)
            self.assertIn(new.rsplit(b'\n', 1)[0], data, name)
        self.assertIn(b'dispatch "oxtbResourceOffer" to stack "oxtbHelp"', data)
        self.assertNotIn(b'put resourceGetFolder("stack", true) & slash & tTag into tFile', data)

    def test_its_words_keep_clear_of_the_scroll_bar(self):
        # contentUpdateSize made each field of a page 15 pixels narrower
        # than the page and centred it, so with the page's scroll bar 20
        # wide its words ran under it; the field is narrower by what the
        # page's scroll bar and the field's margin take (the engine test
        # lays pages out and measures them)
        data = read(PALETTES, 'revresourcecenter.rev')
        old = read(SCRIPTS, 'rc-content-size.old.txt').replace(b'\r\n', b'\n')
        new = read(SCRIPTS, 'rc-content-size.new.txt').replace(b'\r\n', b'\n')
        self.assertIn(b'of this card of me - 15 into tNewWidth', old)
        self.assertNotIn(old, data)
        self.assertIn(new.rsplit(b'\n', 1)[0], data)
        self.assertIn(b'max(15, 2 * (the scrollbarWidth of tGroup + 3 - the rightMargin of pObject))', new)
        self.assertEqual(data.count(b'private command contentUpdateSize pObject'), 1)

    def test_the_library_answers_both(self):
        text = read(LIBRARY).decode('utf-8')
        for handler in ('command oxtbResourceFind pType, pTag', 'command oxtbResourceOffer pType, pTag',
                        'command oxtbResourceCenterPageWords pStack'):
            self.assertIn(handler, text)
        self.assertIn('      oxtbResourceCenterPageWords tStack\n', text)
        # the samples' buttons' words, light on the system's dark face
        self.assertIn('command oxtbResourceCenterButtonWords pStack', text)
        self.assertIn('      oxtbResourceCenterButtonWords tStack\n', text)

    def test_each_phrase_can_be_reached(self):
        # oxtbResourceCenterPhrases are tried in order: a phrase whose old
        # words hold an earlier phrase's would never be found, and a
        # phrase whose new words hold a later phrase's old ones would be
        # changed again. No new words name Revolution, Rev or Transcript,
        # so nothing of them is left and a second time changes nothing.
        text = read(LIBRARY).decode('utf-8')
        body = text[text.index('function oxtbResourceCenterPhrases'):text.index('end oxtbResourceCenterPhrases')]
        phrases = re.findall(r'(?m)^   put "([^"]*)" & tab & "([^"]*)"(?: & return)? after tPhrases$', body)
        self.assertEqual(len(phrases), body.count(' after tPhrases'))
        self.assertGreater(len(phrases), 30)
        for i, (old, new) in enumerate(phrases):
            for later_old, _ in phrases[i + 1:]:
                self.assertNotIn(old, later_old, '%r comes before %r' % (old, later_old))
                self.assertNotIn(later_old, new, '%r is in %r' % (later_old, new))
            for word in ('Revolution', 'revolution', 'Transcript'):
                self.assertNotIn(word, new, new)
            self.assertNotRegex(new, r'\bRev\b')
        # the bare words come last, the whole table but the last ending in
        # return
        self.assertEqual(phrases[-2:], [('Transcript', 'OXTB7'), ('Revolution', 'OXTB7')])
        self.assertEqual(body.count('& return after tPhrases'), len(phrases) - 1)

    def test_its_constants_come_before_their_use(self):
        # a constant read before its line is its own name (engine note 1.2)
        text = read(LIBRARY).decode('utf-8')
        for name in re.findall(r'(?m)^constant (k\w+)', text):
            first = re.search(r'\b%s\b' % name, text).start()
            self.assertEqual(text.rfind('\n', 0, first) + 1, text.find('constant %s' % name), name)


if __name__ == '__main__':
    unittest.main()
