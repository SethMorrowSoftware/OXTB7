"""OXTB7's name and art in the IDE, and what the rebrand leaves alone.

The art is drawn by tools/branding/draw_branding.py; these tests read the
committed files, so they need nothing but Python.
"""
import hashlib
import os
import plistlib
import re
import subprocess
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BRANDING = os.path.join(ROOT, 'tools', 'branding')
SKIN = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'resources', 'community', 'ideSkin')
PALETTES = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'palettes')
RSRC = os.path.join(ROOT, 'engine', 'rsrc')
sys.path.insert(0, BRANDING)
import ico  # noqa: E402
import icns  # noqa: E402
import patch_stacks  # noqa: E402


def read(*parts):
    with open(os.path.join(ROOT, *parts), 'rb') as f:
        return f.read()


def pixels(path):
    with open(path, 'rb') as f:
        return ico.png_rgba(f.read())


def sha256(*parts):
    return hashlib.sha256(read(*parts)).hexdigest()


class Art(unittest.TestCase):
    def test_sizes_are_the_ones_the_ide_lays_out(self):
        for name, size in (('splash.png', (591, 306)), ('about-background.png', (532, 327)),
                           ('logo.png', (201, 54)), ('logo@extra-high.png', (402, 108)),
                           ('logo-8.png', (248, 152))):
            w, h, _ = pixels(os.path.join(SKIN, name))
            self.assertEqual((w, h), size, name)

    def test_splash_is_opaque_and_light_under_the_status_line(self):
        # home.rev makes the splash's alpha the window's shape, and writes the
        # loading status in black at 187,267
        w, h, rows = pixels(os.path.join(SKIN, 'splash.png'))
        self.assertTrue(all(row[i] == 255 for row in rows for i in range(3, len(row), 4)),
                        'the splash has see-through pixels, which would cut holes in its window')
        x1, y1, x2, y2 = 0, 245, 591, 290
        for y in range(y1, y2):
            for x in range(x1, x2):
                r, g, b = rows[y][4 * x:4 * x + 3]
                self.assertGreater((r + g + b) / 3, 190, 'dark pixel at %d,%d under the status line' % (x, y))

    def test_about_background_is_white_where_the_about_box_writes(self):
        w, h, rows = pixels(os.path.join(SKIN, 'about-background.png'))
        self.assertTrue(all(row[i] == 255 for row in rows for i in range(3, len(row), 4)))
        for y in range(110, h):
            self.assertEqual(rows[y], b'\xff' * 4 * w, 'row %d is not plain white' % y)

    def test_icons_are_whole(self):
        lines = ico.check(read('engine', 'rsrc', 'development.ico'))
        self.assertEqual(len(lines), 7)
        problems, _ = icns.check(read('engine', 'rsrc', 'LiveCode.icns'))
        self.assertEqual(problems, [])
        self.assertEqual(pixels(os.path.join(RSRC, 'appicon-dev-32.png'))[:2], (32, 32))

    def test_standalones_keep_their_icons(self):
        # An app built with OXTB7 looks as it did when built with OXT Lite 7
        self.assertEqual(sha256('engine', 'rsrc', 'appicon-32.png'),
                         '36499931637050ee5b0a6c75813de9e2fcdb71c575a94740e238c6a1be212578')
        self.assertEqual(sha256('engine', 'rsrc', 'standalone.ico'),
                         '9b8b1106362d57a2d3508458f9ce668153acd82b7ac208f3f0c379d35c3c83b2')
        self.assertEqual(sha256('engine', 'rsrc', 'Standalone.icns'),
                         'bf5609d186f8cb35b4f132a58a17d8266237329742a49aae76ea12ecc8587af0')

    def test_only_the_ide_engine_takes_the_new_window_icon(self):
        gyp = read('engine', 'engine.gyp').decode('utf-8').replace('\r\n', '\n')  # CRLF in a Windows checkout
        targets = {}
        for m in re.finditer(r"'target_name': '([\w-]+)'", gyp):
            targets[m.group(1)] = m.start()
        names = sorted(targets, key=targets.get)

        def body(name):
            i = names.index(name)
            end = targets[names[i + 1]] if i + 1 < len(names) else len(gyp)
            return gyp[targets[name]:end]
        self.assertIn('appicon-dev.cpp', body('development'))
        self.assertNotIn('src/appicon.cpp', body('development'))
        self.assertIn('src/appicon.cpp', body('standalone'))
        self.assertNotIn('appicon-dev', body('standalone'))
        self.assertIn('rsrc/appicon-dev-32.png', body('encode_dev_app_icon'))


class Names(unittest.TestCase):
    def test_stacks_are_rebranded(self):
        self.assertEqual(subprocess.call([sys.executable, os.path.join(BRANDING, 'patch_stacks.py'), '--check']), 0)
        menubar = read('ide', 'Tools', 'Toolset', 'palettes', 'revmenubar.rev')
        self.assertIn(b'put "OXTB7" into tTitle', menubar)
        self.assertNotIn(b'"OXTL7"', menubar)

    def test_stack_patches_keep_every_length(self):
        for name, changes in patch_stacks.PATCHES.items():
            for old, new, _ in changes:
                self.assertEqual(len(old), len(new), (name, old))
            data = read('ide', 'Tools', 'Toolset', 'palettes', name)
            self.assertEqual(data[:8], b'REVO7000', name)

    def test_stack_patch_refuses_a_changed_stack(self):
        with self.assertRaises(SystemExit):
            patch_stacks.patch(b'nothing to see', [(b'OXTL', b'OXTB', 1)], 'x')
        self.assertEqual(patch_stacks.patch(b'a OXTL b', [(b'OXTL', b'OXTB', 1)], 'x'), b'a OXTB b')
        self.assertEqual(patch_stacks.patch(b'a OXTB b', [(b'OXTL', b'OXTB', 1)], 'x'), b'a OXTB b')

    def test_preferences_file_and_folders_keep_their_names(self):
        # Users' existing preferences, logs and "My OXTL" folder stay where
        # they are: the rebrand leaves home.rev alone
        home = read('ide', 'Tools', 'Toolset', 'home.rev')
        self.assertIn(b'constant kProductName = "OXTL"', home)
        self.assertIn(b'"/My OXTL"', home)

    def test_about_text(self):
        text = read('ide', 'Tools', 'about.txt')
        self.assertTrue(text.startswith(b'OXTB7\r\r'))
        self.assertNotIn(b'oxtl7', text)
        self.assertIn(b'Thanks to the following who supported the production of Open Source LiveCode Community', text)
        self.assertNotIn(b'Seth Morrow', text)

    def test_file_dialogs_offer_the_same_files(self):
        back = read('ide', 'Tools', 'Toolset', 'libraries', 'revbackscriptlibrary.livecodescript').decode('latin-1')
        common = read('ide', 'Tools', 'Toolset', 'libraries', 'revcommonlibrary.livecodescript').decode('latin-1')
        self.assertEqual(back.count('type "OXTB7 Stack|oxtstack,livecode,rev|RSTK"'), 5)
        self.assertIn('type "OXTB7 Stacks|oxtstack,livecode,rev,mc|RSTK,MSTK"', common)
        self.assertIn('type "OXTB7 Stacks|oxtstack,livecode,rev,mc,livecodescript|RSTK,MSTK"', common)
        self.assertNotIn('oxtl7 Stack', back + common)

    def test_windows_version_info(self):
        rc = read('engine', 'rsrc', 'development.rc').decode('latin-1')
        self.assertIn('"ProductName",\t\t"OXTB7\\0"', rc)
        self.assertIn('"FileDescription",\t"OXTB7 for Windows\\0"', rc)
        # the executable keeps its name, so shortcuts and scripts that start it still do
        self.assertIn('"OriginalFilename",\t"oxtl7.exe\\0"', rc)

    def test_mac_bundle(self):
        plist = plistlib.loads(read('engine', 'rsrc', 'LiveCode-Info.plist'))
        self.assertEqual(plist['CFBundleName'], 'OXTB7')
        self.assertEqual(plist['CFBundleExecutable'], '$(PRODUCT_NAME)')
        self.assertEqual(plist['CFBundleIdentifier'], 'com.runrev.livecode')
        self.assertIn('oxtstack', plist['CFBundleDocumentTypes'][0]['CFBundleTypeExtensions'])

    def test_engine_keeps_its_file_name(self):
        gyp = read('engine', 'engine.gyp').decode('utf-8').replace('\r\n', '\n')  # CRLF in a Windows checkout
        self.assertIn("'target_name': 'development',\n\t\t\t'product_name': 'oxtl7',", gyp)


if __name__ == '__main__':
    unittest.main()
