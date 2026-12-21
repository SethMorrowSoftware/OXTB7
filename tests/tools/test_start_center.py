"""The Start Center, OXTB7's own (OpenXTalk Beyond 7).

OXT Lite 7's Start Center called setStackTheme, which no library has, so
it stopped before its card's preOpenCard; its links went to LiveCode's
pages, which are gone, in LiveCode's green. Now its preOpenStack and
launchResource hand the links to libraries/oxtbhelp.livecodescript, its
pictures are drawn by tools/branding/draw_startcenter.py, and revCore's
ideCoreEditionColour is the colour of the look chosen
(tools/branding/patch_stacks.py). tests/ide/start-center.livecodescript
opens it with the engine; this holds the files.
"""
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOLSET = os.path.join(ROOT, 'ide', 'Tools', 'Toolset')
LIBRARY = os.path.join(TOOLSET, 'libraries', 'oxtbhelp.livecodescript')
PICTURES = os.path.join(TOOLSET, 'resources', 'startcenter')
BRANDING = os.path.join(ROOT, 'tools', 'branding')
SCRIPTS = os.path.join(BRANDING, 'scripts')
sys.path.insert(0, BRANDING)
import draw_startcenter  # noqa: E402
import draw_toolbar  # noqa: E402
import ico  # noqa: E402


def read(path):
    with open(path, 'rb') as f:
        return f.read()


def text(path):
    # a Windows checkout gives the text files CRLF line ends
    return read(path).replace(b'\r\n', b'\n')


def library():
    return text(LIBRARY).decode('utf-8')


def handler(text, kind, name):
    start = text.index('%s %s' % (kind, name))
    return text[start:text.index('end %s' % name, start)]


def links():
    """oxtbStartCenterLinks' lines, each [group, title, line, picture, tag]"""
    body = handler(library(), 'function', 'oxtbStartCenterLinks')
    out = []
    for m in re.finditer(r"^   put (.*?) (?:& return )?after tLinks$", body, re.M):
        parts = [p.strip() for p in re.split(r'& tab &', m.group(1))]
        out.append([p[1:-1] if p.startswith('"') else '' for p in parts])
    return out


def help_tags():
    """the tags oxtbHelpAction answers"""
    return re.findall(r'^      case "([^"]+)"$', handler(library(), 'function', 'oxtbHelpAction'), re.M)


class TheLinks(unittest.TestCase):

    def test_eight_links_in_the_start_centers_places(self):
        self.assertEqual([link[0] for link in links()],
                         ['intro_video', 'beginners_guide', 'first_app', 'university',
                          'tutorials', 'sample_stacks', 'forum', 'dictionary'])

    def test_getting_started_has_a_line_under_each_title_and_resources_none(self):
        for link in links()[:4]:
            self.assertTrue(link[1] and link[2], link)
        for link in links()[4:]:
            self.assertTrue(link[1], link)
            self.assertEqual(link[2], '', link)

    def test_every_link_opens_what_a_help_menu_tag_opens(self):
        tags = help_tags()
        for link in links():
            self.assertIn(link[4], tags, link)

    def test_every_link_has_its_picture(self):
        for link in links():
            self.assertIn(link[3], draw_startcenter.ICONS, link)
        self.assertEqual(sorted(link[3] for link in links()), sorted(draw_startcenter.ICONS))

    def test_no_word_of_livecodes_old_links(self):
        words = ' '.join(' '.join(link[1:3]) for link in links())
        for old in ('LiveCode', 'University', 'YouTube', 'Tutorial', 'Sample Stacks'):
            self.assertNotIn(old, words)

    def test_source_code_is_the_repository(self):
        body = handler(library(), 'function', 'oxtbHelpAction')
        self.assertIn('case "Source Code"\n         return "url" & tab & kRepository\n', body)


class ThePictures(unittest.TestCase):

    def test_every_picture_is_there_at_each_density_and_no_other(self):
        expected = set()
        for name, svg, w, h in draw_startcenter.pictures():
            for suffix, scale in draw_toolbar.DENSITIES:
                path = os.path.join(PICTURES, name + suffix + '.png')
                self.assertTrue(os.path.isfile(path), path)
                with open(path, 'rb') as f:
                    width, height, rows = ico.png_rgba(f.read())
                self.assertEqual((width, height), (w * scale, h * scale), path)
                expected.add(name + suffix + '.png')
        self.assertEqual({f for f in os.listdir(PICTURES) if f.endswith('.png')}, expected)

    def test_they_are_lucides_with_its_licence(self):
        self.assertEqual(text(os.path.join(PICTURES, 'LICENSE')),
                         text(os.path.join(BRANDING, 'lucide', 'LICENSE')))
        for icon in draw_startcenter.ICONS.values():
            source = read(os.path.join(BRANDING, 'lucide', icon + '.svg'))
            self.assertTrue(source.startswith(b'<!-- @license lucide-static v0.469.0 - ISC -->'), icon)

    def test_they_are_white_lines_on_nothing(self):
        # drawn on the button's square of the look's colour
        for name in draw_startcenter.ICONS:
            with open(os.path.join(PICTURES, name + '@ultra-high.png'), 'rb') as f:
                w, h, rows = ico.png_rgba(f.read())
            opaque = [row[4 * x:4 * x + 3] for row in rows for x in range(w) if row[4 * x + 3] > 200]
            self.assertGreater(len(opaque), 200, name)
            for r, g, b in opaque:
                self.assertGreater(min(r, g, b), 240, name)
            self.assertEqual(rows[0][3], 0, name)


class TheStacks(unittest.TestCase):

    def stack(self, name):
        return read(os.path.join(TOOLSET, 'palettes', name))

    def test_the_start_center_no_longer_calls_a_handler_nobody_has(self):
        data = self.stack('revstartcenter.livecode')
        self.assertFalse(b'setStackTheme "revStartCenter"' in data)
        self.assertIn(b'      dispatch "oxtbStartCenterSetup" to stack "oxtbHelp"\n', data)
        # nothing in the IDE or its libraries has it
        for dirpath, _, files in os.walk(TOOLSET):
            for name in files:
                self.assertFalse(re.search(rb'(?m)^\s*(on|command) setStackTheme\b',
                                           read(os.path.join(dirpath, name))), name)

    def test_the_start_center_still_opens_on_its_menu_card(self):
        new = text(os.path.join(SCRIPTS, 'startcenter-preopen.new.txt'))
        self.assertIn(b'   put true into sDontShowVideo\n   go card "menu"\n', new)

    def test_the_links_go_to_the_library_and_the_samples_open_from_their_files(self):
        old = text(os.path.join(SCRIPTS, 'startcenter-launch.old.txt'))
        new = text(os.path.join(SCRIPTS, 'startcenter-launch.new.txt'))
        # the samples come with the IDE: each opens from its own file, as
        # LiveCode's did when its download from livecodeshare.runrev.com
        # (gone) failed; one that answered with what is not a stack opened
        # nothing (tests/ide/start-center.livecodescript, checkSamples)
        self.assertIn(b'go stack url (the sample_download of group pResource)', old)
        self.assertNotIn(b'sample_download', new)
        self.assertNotIn(b'go stack url', new)
        self.assertIn(b'      case "sample_4"\n', new)
        self.assertIn(b'         if there is a stack tStackName then\n            go stack tStackName\n'
                      b'         else\n            go stack (the sample_stack of group pResource)\n', new)
        self.assertIn(b'      default\n', new)
        self.assertIn(b'dispatch "oxtbStartCenterLaunch" to stack "oxtbHelp" with pResource', new)
        self.assertFalse(b'livecode.com/links' in self.stack('revstartcenter.livecode'))

    def test_the_edition_colour_is_the_looks(self):
        data = self.stack('revCore.livecode')
        self.assertIn(b'      return value("oxtbAccent()", stack "oxtbHelp")\n', data)
        self.assertFalse(b'return "173,208,54"' in data)

    def test_the_library_knows_each_looks_colour(self):
        # oxtbAccent's colours are the accents the looks' pictures are
        # drawn in (draw_toolbar.LOOKS: orange, the default folder's, has
        # no name there)
        body = handler(library(), 'function', 'oxtbAccent')
        accents = {}
        cases = []
        for line in body.splitlines():
            m = re.match(r'\s+case "([^"]+)"$', line)
            if m:
                cases.append(m.group(1))
            m = re.match(r'\s+return "(\d+),(\d+),(\d+)"$', line)
            if m:
                for case in cases or ['']:
                    accents[case] = '#%02X%02X%02X' % tuple(int(v) for v in m.groups())
                cases = []
        looks = dict(draw_toolbar.LOOKS)
        looks['orange'] = looks.pop('')
        looks['beyond-green'] = looks['green']
        for look, colour in looks.items():
            self.assertEqual(accents.get(look, accents['']).upper(), colour.upper(), look)
        self.assertEqual(accents['classic'], draw_toolbar.ACCENT)
        self.assertEqual(accents[''], dict(draw_toolbar.COLOURS)['green'])


class TheLibrary(unittest.TestCase):

    def test_constants_are_declared_before_they_are_used(self):
        # the engine reads a constant used above its declaration as its
        # own name
        lines = library().splitlines()
        declared = {}
        for n, line in enumerate(lines):
            m = re.match(r'constant (k\w+) =', line)
            if m:
                declared[m.group(1)] = n
        for n, line in enumerate(lines):
            if line.lstrip().startswith('--') or line.startswith('constant '):
                continue
            for name in re.findall(r'\bk[A-Z]\w*', line):
                self.assertIn(name, declared, line)
                self.assertLess(declared[name], n, line)


if __name__ == '__main__':
    unittest.main()
