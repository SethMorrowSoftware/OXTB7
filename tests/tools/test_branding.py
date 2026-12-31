"""OXTB7's name and art in the IDE, and what the rebrand leaves alone.

The art is drawn by tools/branding/draw_branding.py; these tests read the
committed files, so they need nothing but Python.
"""
import hashlib
import os
import plistlib
import re
import struct
import subprocess
import sys
import unittest
import zlib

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

    def test_every_engine_icon_is_oxtb7s(self):
        # The IDE, the default standalone icon and the installer share the
        # icon; stack files share the document icon. None is OXT Lite 7's
        # "OXT L7" or LiveCode's any more.
        old = {'36499931637050ee5b0a6c75813de9e2fcdb71c575a94740e238c6a1be212578',
               '9b8b1106362d57a2d3508458f9ce668153acd82b7ac208f3f0c379d35c3c83b2',
               'bf5609d186f8cb35b4f132a58a17d8266237329742a49aae76ea12ecc8587af0'}
        for name in ('development.ico', 'standalone.ico', 'installer.ico', 'document.ico'):
            self.assertEqual(len(ico.check(read('engine', 'rsrc', name))), 7, name)
        for name in ('LiveCode.icns', 'Standalone.icns', 'Installer.icns', 'LiveCodeDoc.icns', 'StandaloneDoc.icns'):
            self.assertEqual(icns.check(read('engine', 'rsrc', name))[0], [], name)
        for name in ('appicon-32.png', 'standalone.ico', 'Standalone.icns', 'development.ico'):
            self.assertNotIn(sha256('engine', 'rsrc', name), old, name)
        self.assertEqual(read('engine', 'rsrc', 'standalone.ico'), read('engine', 'rsrc', 'development.ico'))
        self.assertEqual(read('engine', 'rsrc', 'LiveCodeDoc.icns'), read('engine', 'rsrc', 'StandaloneDoc.icns'))
        self.assertEqual(pixels(os.path.join(RSRC, 'appicon-32.png'))[:2], (32, 32))


    def test_the_7_stands_out_on_the_icon(self):
        # People took 7.4.2's icon ("BEYOND 7" in small letters) for
        # OXT-Beyond's: the "7" in the logo's flame now fills much of the
        # lower right quarter (7.4.2's 256-pixel icon: 4%; now about 18%)
        for size in (64, 128, 256, 512, 1024):
            w, h, rows = pixels(os.path.join(BRANDING, 'png', 'oxtb7-%d.png' % size))
            flame = 0
            for y in range(h // 2, h):
                for x in range(w // 2, w):
                    r, g, b, a = rows[y][4 * x:4 * x + 4]
                    flame += a > 200 and r > 230 and 90 < g < 200 and b < 80
            self.assertGreater(flame / ((w - w // 2) * (h - h // 2)), 0.12, size)
        with open(os.path.join(BRANDING, 'svg', 'icon.svg'), encoding='utf-8') as f:
            self.assertNotIn('class="beyond"', f.read())


OLDER_FORMATS = {
    'palettes/revProjectBrowser.livecode': b'REVO2700',
    '../Resources/Object Libraries/revObjectLibrary.rev': b'REVO2700',
    '../Resources/Start Center/samples/sample_1/Balls.livecode': b'REVO5500',
    '../Resources/Start Center/samples/sample_2/BookLibrary.livecode': b'REVO5500',
    '../Resources/Start Center/samples/sample_3/mobileTemplate.livecode': b'REVO5500',
    '../Resources/Start Center/samples/sample_4/balloon.livecode': b'REVO5500',
    # MetaCard 2.4's format, which starts with a shell script's lines
    '../Plugins/revexample.rev': b'#!/bin/s',
    '../Plugins/Navigator.rev': b'REVO2700',
}


class Names(unittest.TestCase):
    def test_stacks_are_rebranded(self):
        self.assertEqual(subprocess.call([sys.executable, os.path.join(BRANDING, 'patch_stacks.py'), '--check']), 0)
        menubar = read('ide', 'Tools', 'Toolset', 'palettes', 'revmenubar.rev')
        self.assertIn(b'put "OXTB7" into tTitle', menubar)
        self.assertNotIn(b'"OXTL7"', menubar)

    def test_stack_patches_keep_every_length(self):
        for name in set(patch_stacks.PATCHES) | set(patch_stacks.REGIONS) | set(patch_stacks.PICTURES):
            data = read('ide', 'Tools', 'Toolset', *name.split('/'))
            for old, new, _ in patch_stacks.changes_for(name, data):
                self.assertEqual(len(old), len(new), (name, old[:40]))
            # each stack in the format it was imported in: the Project
            # Browser (LiveCode 7.1.4's) and the Object Library's controls
            # (2004's) in the 2.7 format, the Start Center's samples in the
            # 5.5 one, every other stack in the 7 format
            self.assertEqual(data[:8], OLDER_FORMATS.get(name, b'REVO7000'), name)

    def test_stack_patch_refuses_a_changed_stack(self):
        with self.assertRaises(SystemExit):
            patch_stacks.patch(b'nothing to see', [(b'OXTL', b'OXTB', 1)], 'x')
        self.assertEqual(patch_stacks.patch(b'a OXTL b', [(b'OXTL', b'OXTB', 1)], 'x'), b'a OXTB b')
        self.assertEqual(patch_stacks.patch(b'a OXTB b', [(b'OXTL', b'OXTB', 1)], 'x'), b'a OXTB b')

    def test_handler_replacement_keeps_the_length(self):
        old = b'command x\n  put 1 into y\n  put 2 into z\nend x'
        new = patch_stacks.padded(old, b'command x\n  put 3 into y\nend x')
        self.assertEqual(len(new), len(old))
        self.assertTrue(new.startswith(b'command x\n  put 3 into y\n  --'))
        self.assertTrue(new.endswith(b'\nend x'))
        with self.assertRaises(SystemExit):
            patch_stacks.padded(b'short', b'much longer than that')

    def test_the_object_librarys_notes_say_what_a_standalone_gets(self):
        # its 15 scripted controls said to transfer the "Revolution Icons"
        # library with the Distribution Builder, names of 2004. Their
        # pictures are in Standard Images; the 7 that use only the pictures
        # their button is set to say the builder copies them, and the 8 that
        # switch to pictures their custom properties name say to keep those
        # in the stack (tests/ide/object-library.livecodescript checks which
        # is which, on the controls themselves)
        objects = read('ide', 'Tools', 'Resources', 'Object Libraries', 'revObjectLibrary.rev')
        for word in (b'Revolution', b'Distribution Builder', b'tranferred'):
            self.assertNotIn(word, objects)
        self.assertEqual(objects.count(patch_stacks.OBJECT_COPIED), 7)
        self.assertEqual(objects.count(patch_stacks.OBJECT_KEEP), 8)
        # the description field as it was saved: the first control's words
        library = read('ide', 'Tools', 'Toolset', 'palettes', 'revimagelibrary.rev')
        self.assertNotIn(b'Revolution Icons', library)
        self.assertEqual(library.count(patch_stacks.OBJECT_COPIED), 1)
        # what the notes say of the builder: it copies, from Standard Images
        # among others, the pictures a stack's buttons are set to, and these
        # five are the properties it reads them from
        builder = read('ide', 'Tools', 'Toolset', 'libraries', 'revsaveasstandalone.livecodescript')
        self.assertIn(b'repeat for each item tIcon in "icon,disabledicon,hilitedicon,visitedicon,armedicon"', builder)
        self.assertIn(b'put "revGeneralIcons" & return', builder)
        self.assertIn(b'revEnumerateIcons tLine', builder)

    def test_navigators_notes_name_oxtb7(self):
        # Development > Plugins > Navigator, Geoff Canyon's of 2003: its
        # notes name OXTB7 or the 2.0 IDE, not Revolution, and no longer
        # say its DO command needs a licensed copy (not the Starter Kit).
        # The one Revolution left is a script's answer on an engine older
        # than 2.5, kept as every script is; what he wrote of himself stays.
        # (tests/ide/navigator-notes.livecodescript reads the notes in the
        # engine: no bold word moved, no line of padding.)
        navigator = read('ide', 'Tools', 'Plugins', 'Navigator.rev')
        self.assertEqual(navigator[:8], b'REVO2700')
        self.assertEqual(navigator.count(b'Revolution'), 1)
        self.assertIn(b'\n    if the version < 2.5 then\n'
                      b'      answer "This features works only with version 2.0 or newer of Revolution"', navigator)
        for gone in (b'Starter Kit', b'licensed copy', b'Revolution/MetaCard'):
            self.assertNotIn(gone, navigator)
        self.assertEqual(navigator.count(b'in the OXTB7 (or MetaCard) environment'), 2)
        self.assertEqual(navigator.count(b'This feature works only with OXTB7.'), 2)
        for kept in (b'Geoff Canyon', b'www.inspiredlogic.com', b'If you need this to work in 1.1.1'):
            self.assertIn(kept, navigator)

    def test_the_start_centers_samples_name_oxtb7(self):
        # what a reader of the four samples sees: the Book Library's
        # introduction (kept as UTF-16, as a field whose text was ever
        # Unicode keeps it, with a copy in the Inspector's table), the
        # Balloon Game's comments and the identifiers a sample built for
        # iOS or Android is given
        samples = os.path.join('ide', 'Tools', 'Resources', 'Start Center', 'samples')
        for folder, name in (('sample_1', 'Balls.livecode'), ('sample_2', 'BookLibrary.livecode'),
                             ('sample_3', 'mobileTemplate.livecode'), ('sample_4', 'balloon.livecode')):
            data = read(*(samples.split(os.sep) + [folder, name]))
            for word in ('LiveCode', 'Revolution', 'RunRev', 'runrev'):
                self.assertNotIn(word.encode('utf-16-be'), data, (name, word))
                # what is left is a folder in the paths of the authors'
                # own machines, in the samples' Standalone Settings and
                # images' files, which are kept as they were
                for m in re.finditer(word.encode('ascii'), data):
                    self.assertEqual(data[m.start() - 1:m.start()], b'/', (name, data[m.start() - 30:m.end() + 20]))
            self.assertNotIn(b'com.runrev.', data, name)
        library = read(*(samples.split(os.sep) + ['sample_2', 'BookLibrary.livecode']))
        self.assertEqual(library.count(patch_stacks.SAMPLE_SQL_NEW.encode('utf-16-be')), 1)
        self.assertEqual(library.count(patch_stacks.SAMPLE_SQL_NEW.encode('ascii')), 1)
        self.assertIn(b'   if there is a folder specialFolderPath("documents") then', library)
        balloon = read(*(samples.split(os.sep) + ['sample_4', 'balloon.livecode']))
        self.assertEqual(balloon.count(b'## The mouseUp message is sent by OXTB7 when'), 2)
        self.assertNotIn(b'sent by LiveCode', balloon)

    def test_the_android_identifier_answer_has_no_runrev_example(self):
        settings = read('ide', 'Tools', 'Toolset', 'palettes', 'revstandalonesettings.rev')
        self.assertNotIn(b'com.runrev.app', settings)
        self.assertNotIn(b'seperated', settings)
        self.assertEqual(settings.count(b'For example com.example.app_1 is valid while com.example.app.1 is invalid.'), 3)

    def test_preferences_carry_over_from_oxt_lite_7(self):
        home = read('ide', 'Tools', 'Toolset', 'home.rev')
        # OXTB7's own preferences file (oxtb7.rev), logs and crash reports
        self.assertIn(b'constant kProductName = "OXTB"', home)
        # filled from OXT Lite 7's oxtl7.rev when it does not exist yet
        self.assertIn(b'put sPreferencesPath & "/oxtl7.rev" into tOldNewPreferencesStackFile', home)
        self.assertIn(b'if there is no file tPreferencesStackFile7 and there is a file tOldNewPreferencesStackFile then',
                      home)

    def test_user_folder_falls_back_to_oxt_lite_7s(self):
        home = read('ide', 'Tools', 'Toolset', 'home.rev')
        self.assertIn(b'put "OXTB,OXTL" into tN', home)
        self.assertIn(b'put "oxtb,oxtl" into tN', home)
        self.assertIn(b'if there is no folder (tPath & item 1 of tN) and there is a folder (tPath & item 2 of tN) '
                      b'then delete item 1 of tN', home)
        self.assertNotIn(b'"/My OXTL"', home)
        # (that OXTB7's own is made: tests/ide/user-folder.livecodescript)

    def test_windows_associations_are_oxtb7s_own(self):
        home = read('ide', 'Tools', 'Toolset', 'home.rev')
        self.assertNotIn(b'OXTLStack', home)
        self.assertNotIn(b'OXTLScriptOnlyStack', home)
        self.assertEqual(home.count(b'OXTBStack'), 5)

    def test_updater_record_matches_the_toolset(self):
        self.assertEqual(subprocess.call([sys.executable, os.path.join(ROOT, 'tools', 'update_baseline.py'), '--check']), 0)
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'updates', 'oxtb7-update.oxtstack')))

    def test_no_oxt_lite_7_name_left_in_the_ide(self):
        # Only the image path saved in revAbout (never shown), the legacy
        # database drivers' download address, and the places that read OXT
        # Lite 7's files to carry them over still name it
        allowed = (b'Resurrection', b'oxtl7.rev', b'"OXTB,OXTL"', b'"oxtb,oxtl"', b'(My OXTL)',
                   b' -- OXTL', b'OXTL7-updates/LegacyDriverInstaller')
        for dirpath, _, files in os.walk(os.path.join(ROOT, 'ide', 'Tools', 'Toolset')):
            for name in files:
                with open(os.path.join(dirpath, name), 'rb') as f:
                    data = f.read()
                for m in re.finditer(rb'(?i)oxtl', data):
                    around = data[max(0, m.start() - 60):m.end() + 40]
                    self.assertTrue(any(a in around for a in allowed), (name, around))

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

    def test_no_answer_or_ask_in_the_ide_names_livecode_or_revolution(self):
        # The IDE's answers, questions and errors (in its scripts and in the
        # scripts of its stacks) say OXTB7. Only the file types of stacks
        # saved for older engines keep LiveCode's name, which is the
        # format's; the coloured copies of old scripts kept in stacks
        # (lines that start with "<") are never shown.
        statement = re.compile(rb'^[ \t]*(answer|ask|throw)\b[^\n]*$', re.M)
        brand = re.compile(rb'"[^"\n]*(LiveCode|Livecode|Revolution|RunRev|OXT Lite)[^"\n]*"')
        allowed = re.compile(rb'"Legacy LiveCode Stack \([0-9.]+\)\|')
        found = []
        for dirpath, _, files in os.walk(os.path.join(ROOT, 'ide', 'Tools', 'Toolset')):
            for name in files:
                with open(os.path.join(dirpath, name), 'rb') as f:
                    data = f.read()
                for m in statement.finditer(data):
                    words = allowed.sub(b'', m.group())
                    if brand.search(words):
                        found.append((name, m.group().strip()[:100]))
        self.assertEqual(found, [])

    def test_the_message_boxs_check_boxes_name_the_ide(self):
        stack = read('ide', 'Tools', 'Toolset', 'palettes', 'revmessagebox.rev')
        self.assertFalse(b'Show Revolution UI' in stack)
        for words in (b'Variables', b'Messages', b'Front Scripts', b'Back Scripts'):
            label = b"Show the IDE's own " + words
            # a whole label, its length before it and nothing after it
            self.assertTrue(struct.pack('>H', len(label)) + label + b'\x00' in stack, label)

    def test_preferences_name_windows_and_macos_as_they_are_now(self):
        prefs = read('ide', 'Tools', 'Toolset', 'palettes', 'revpreferencesgui.rev')
        self.assertFalse(b'Windows XP' in prefs)
        # a right-aligned label: its spaces before its words, which show as
        # nothing; the field's text and the copy it is put back from
        self.assertEqual(prefs.count(b'\x00\x1e   Crash reporting on Windows:'), 2)
        self.assertFalse(b'saving files on MacOS' in prefs)
        self.assertTrue(b'2Add .oxtstack extension when saving files on macOS\x00' in prefs)

    def test_find_and_replace_names_the_view_menus_item(self):
        # it pointed at "Revolution UI Stacks in Lists", an item the View
        # menu no longer has
        search = read('ide', 'Tools', 'Toolset', 'palettes', 'revsearch.rev')
        menubar = read('ide', 'Tools', 'Toolset', 'palettes', 'revmenubar.rev')
        # (the coloured copy of the old script kept in the stack is left)
        self.assertFalse(b"'Revolution UI Stacks in Lists' from the View menu.\"" in search)
        self.assertEqual(search.count(b"choose 'OXTB7 UI Elements in Lists' from the View menu.\""), 2)
        self.assertIn(b'toggleMenuItem("OXTB7 UI Elements in Lists"', menubar)

    def test_the_file_menu_does_not_offer_to_share_on_revonline(self):
        # RevOnline, where File > Share This Stack... sent a stack, has
        # closed; the menu as built and its saved text, which also listed
        # the recent files of the machine OXT Lite was saved on
        menubar = read('ide', 'Tools', 'Toolset', 'palettes', 'revmenubar.rev')
        self.assertFalse(b'put enableMenuItem("Share This Stack..."' in menubar)
        self.assertFalse(b'\n(Share This Stack...\n' in menubar)
        self.assertTrue(b'(&Revert to Saved...' + b' ' * 23 + b'\n-\n(Standalone Application Settings...\n' in menubar)
        self.assertTrue(b'Open Recent File\n\t(None Found' in menubar)
        for name in (b'toolicons.oxtstack', b'macRemover.livecode', b'Video-test-play.livecode', b'MQTT.oxtstack'):
            self.assertFalse(name in menubar, name)
        # the items round it are built as before
        for item in (b'put enableMenuItem("&Revert to Saved...", tIsUserTarget',
                     b'put enableMenuItem("Standalone Application Settings...", tIsUserTarget)'):
            self.assertTrue(item in menubar, item)

    def test_windows_version_info(self):
        rc = read('engine', 'rsrc', 'development.rc').decode('latin-1')
        self.assertIn('"ProductName",\t\t"OXTB7\\0"', rc)
        self.assertIn('"FileDescription",\t"OXTB7 for Windows\\0"', rc)
        self.assertIn('"OriginalFilename",\t"oxtb7.exe\\0"', rc)
        self.assertNotIn('oxtl7', rc)

    def test_mac_bundle(self):
        plist = plistlib.loads(read('engine', 'rsrc', 'LiveCode-Info.plist'))
        self.assertEqual(plist['CFBundleName'], 'OXTB7')
        self.assertEqual(plist['CFBundleExecutable'], '$(PRODUCT_NAME)')
        self.assertIn('oxtstack', plist['CFBundleDocumentTypes'][0]['CFBundleTypeExtensions'])
        self.assertIn('livecode', plist['CFBundleDocumentTypes'][0]['CFBundleTypeExtensions'])
        self.assertIn('rev', plist['CFBundleDocumentTypes'][0]['CFBundleTypeExtensions'])

    def test_the_finder_calls_the_ides_files_oxtb7_stacks(self):
        # Finder's Kind of a stack, and the copyright its Get Info shows;
        # the identifiers, which macOS keeps the IDE's settings and file
        # links by, are LiveCode's as before
        plist = plistlib.loads(read('engine', 'rsrc', 'LiveCode-Info.plist'))
        self.assertEqual(plist['CFBundleDocumentTypes'][0]['CFBundleTypeName'], 'OXTB7 Stack')
        self.assertEqual(plist['NSHumanReadableCopyright'], '\u00a9 LiveCode Ltd. and the OXTB7 contributors')
        kinds = [t['UTTypeDescription'] for t in plist['UTExportedTypeDeclarations']]
        self.assertEqual(kinds, ['OXTB7 Object', 'OXTB7 Stack', 'OXTB7 Stack', 'OXTB7 Stack'])
        self.assertEqual(plist['CFBundleIdentifier'], 'com.runrev.livecode')
        self.assertEqual([t['UTTypeIdentifier'] for t in plist['UTExportedTypeDeclarations']],
                         ['com.runrev.livecode.objects-1', 'com.runrev.revolution.stack',
                          'com.runrev.livecode.stack', 'com.runrev.livecode.stack'])

    def test_documents_the_engine_writes_name_oxtb7(self):
        odt = read('engine', 'src', 'odt.cpp').decode('utf-8')
        self.assertIn('"<meta:generator>OXTB7/" MC_BUILD_ENGINE_SHORT_VERSION "</meta:generator>"', odt)
        self.assertIn('#include "revbuild.h"', odt)
        ps = read('engine', 'src', 'lnxpsprinter.cpp').decode('utf-8')
        self.assertIn('"%%%%Creator: OXTB7 %s\\n"', ps)
        self.assertIn('"%%%%Page: %d %d\\n", page_count, page_count', ps)
        self.assertNotIn('LiveCode %', ps)
        mac = read('engine', 'src', 'osxprinter.cpp').decode('utf-8')
        self.assertNotIn('LiveCode Custom Paper', mac)

    def test_the_engine_says_why_it_cannot_open_a_display_naming_no_product(self):
        # a standalone says it too; tools/ci/ide_checks.py starts the engine
        # without a display to see it said
        src = read('engine', 'src', 'lnxdcs.cpp').decode('utf-8').replace('\r\n', '\n')  # CRLF in a Windows checkout
        start = src.index('if ((dpy = gdk_display_open(MCdisplayname)) == NULL)')
        block = src[start:src.index('return False;', start)]
        self.assertNotIn('LiveCode', block)
        self.assertIn('This application could not start because', block)
        # gdk_init quits before the message; the name a quote in DISPLAY
        # would close goes to the shell quoted
        self.assertIn('t_gdk_ready = gdk_init_check(0, NULL);', src)
        self.assertNotIn('    gdk_init(0, NULL);', src)
        self.assertIn('memcpy(t_quoted + t_quoted_length, "\'\\\\\'\'", 4);', block)
        self.assertIn("--msgbox '%s' 20 70 2>/dev/null\",\n            t_quoted)", block)
        # and quits with status 1, as gdk_init did
        self.assertIn('if (!t_gdk_ready)\n            exit(1);\n', block)
        self.assertIn("if code != 1:", read('tools', 'ci', 'ide_checks.py').decode('utf-8'))
        stubs = read('engine', 'src', 'linux.stubs').decode('utf-8').replace('\r\n', '\n')
        self.assertIn('\tgdk_init_check: (integer, pointer) -> (integer)\n', stubs)

    def test_the_ide_engine_is_oxtb7(self):
        gyp = read('engine', 'engine.gyp').decode('utf-8').replace('\r\n', '\n')  # CRLF in a Windows checkout
        self.assertIn("'target_name': 'development',\n\t\t\t'product_name': 'oxtb7',", gyp)
        self.assertIn("'<(PRODUCT_DIR)/oxtb7.app/Contents/MacOS'", gyp)
        self.assertNotIn('oxtl7', gyp)


TOOLBAR = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'resources', 'toolbar')
TOOLS = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'resources', 'tools')
TOOLBAR_LIBRARY = os.path.join('ide', 'Tools', 'Toolset', 'libraries', 'oxtbtoolbar.livecodescript')
sys.path.insert(0, BRANDING)
import draw_toolbar  # noqa: E402
import draw_tools  # noqa: E402
import draw_beyond  # noqa: E402


def library_constant(name):
    text = read(TOOLBAR_LIBRARY).decode('utf-8-sig')
    m = re.search(r'^constant %s = "([^"]*)"' % name, text, re.M)
    return m.group(1)


def library_constant_number(name):
    text = read(TOOLBAR_LIBRARY).decode('utf-8-sig')
    return re.search(r'^constant %s = (\d+)' % name, text, re.M).group(1)


def ink(path):
    """how much a picture paints: the sum of its alpha, and the mean
    colour of what it paints"""
    w, h, rows = pixels(path)
    total, rgb = 0, [0, 0, 0]
    for row in rows:
        for x in range(w):
            r, g, b, a = row[4 * x:4 * x + 4]
            total += a
            for i, v in enumerate((r, g, b)):
                rgb[i] += v * a
    return total, [v / max(total, 1) for v in rgb]


def red_pixels(path):
    """how many pixels are the red of the "suppressed" sign"""
    w, h, rows = pixels(path)
    n = 0
    for row in rows:
        for x in range(w):
            r, g, b, a = row[4 * x:4 * x + 4]
            if a > 200 and r > 180 and g < 110 and b < 110:
                n += 1
    return n


class StackPictures(unittest.TestCase):
    """The old logos in the IDE's stacks, replaced byte for byte
    (patch_stacks.PICTURES): OXT Lite 7's "OXT L7" app icon and
    Revolution's "RR" logo in the Inspector's Blending pane."""

    def chunks(self, png):
        i = 8
        while i < len(png):
            length, kind = struct.unpack('>I4s', png[i:i + 8])
            body = png[i + 4:i + 8 + length]
            crc, = struct.unpack('>I', png[i + 8 + length:i + 12 + length])
            yield kind, body, crc
            i += 12 + length

    def test_no_old_picture_is_left(self):
        for name, pictures in patch_stacks.PICTURES.items():
            data = read('ide', 'Tools', 'Toolset', *name.split('/'))
            digests = {hashlib.sha256(png).hexdigest() for png in patch_stacks.pngs(data)}
            for digest, _, _ in pictures:
                self.assertNotIn(digest, digests, name)

    def test_each_new_picture_is_there_and_reads_as_drawn(self):
        for name, pictures in patch_stacks.PICTURES.items():
            data = read('ide', 'Tools', 'Toolset', *name.split('/'))
            for _, new_file, count in pictures:
                new = read('tools', 'branding', 'png', new_file)
                found = [png for png in patch_stacks.pngs(data)
                         if len(png) >= len(new) + 20 and png == patch_stacks.pad_png(new, len(png))]
                self.assertEqual(len(found), count, (name, new_file))
                for png in found:
                    self.assertEqual(ico.png_rgba(png), ico.png_rgba(new), (name, new_file))
                    for kind, body, crc in self.chunks(png):
                        self.assertEqual(zlib.crc32(body) & 0xffffffff, crc, (name, new_file, kind))

    def test_each_picture_is_the_size_of_the_one_it_replaces(self):
        # the old ones' sizes, as the stacks' images are laid out
        sizes = {'oxtb7-64.png': (64, 64), 'oxtb7-32.png': (32, 32), 'oxtb7-63x64.png': (63, 64),
                 'clear-12x16.png': (12, 16), 'geometry-window-220x167.png': (220, 167)}
        for pictures in patch_stacks.PICTURES.values():
            for _, new_file, _ in pictures:
                self.assertEqual(ico.png_size(read('tools', 'branding', 'png', new_file)), sizes[new_file])

    def test_the_clear_buttons_icon_has_no_white_square(self):
        # in a dark IDE the Standalone Settings' Clear buttons showed a
        # white square round their grey circle: what is round it is clear
        # now, and the circle and its "x" are as they were
        width, height, rows = ico.png_rgba(read('tools', 'branding', 'png', 'clear-12x16.png'))
        self.assertEqual((width, height), (12, 16))

        def pixel(x, y):
            return rows[y][x * 4:x * 4 + 4]
        for x, y in ((0, 0), (11, 0), (0, 15), (11, 15), (11, 7), (0, 2), (5, 0)):
            self.assertEqual(pixel(x, y)[3], 0, (x, y))
        # the circle's grey, and the white "x" in it
        self.assertEqual(tuple(pixel(1, 7)), (0xac, 0xac, 0xac, 255))
        self.assertEqual(tuple(pixel(5, 7)), (0xff, 0xff, 0xff, 255))
        self.assertEqual(tuple(pixel(3, 5)), (0xff, 0xff, 0xff, 255))

    def test_the_geometry_panes_window_is_flat_grey_round_the_same_body(self):
        # no Windows XP blue, and the diagram's grey where it was
        width, height, rows = ico.png_rgba(read('tools', 'branding', 'png', 'geometry-window-220x167.png'))
        self.assertEqual((width, height), (220, 167))
        for y in range(height):
            for x in range(width):
                r, g, b, a = rows[y][4 * x:4 * x + 4]
                self.assertEqual(a, 255)
                self.assertLessEqual(max(r, g, b) - min(r, g, b), 2, (x, y))
        for (x, y) in ((5, 25), (110, 80), (110, 160), (214, 140)):
            self.assertEqual(tuple(rows[y][4 * x:4 * x + 3]), (162, 162, 162), (x, y))

    def test_a_picture_too_short_for_the_new_one_is_passed_over(self):
        # revicons.rev holds pictures shorter than clear-12x16.png and its
        # padding: looking for the replaced one must not stop at them
        data = read('ide', 'Tools', 'Toolset', 'palettes', 'revicons.rev')
        new = read('tools', 'branding', 'png', 'clear-12x16.png')
        self.assertTrue(any(len(new) <= len(png) < len(new) + 20 for png in patch_stacks.pngs(data)))
        changes = patch_stacks.picture_changes('palettes/revicons.rev', data)
        self.assertEqual(len(changes), len(patch_stacks.PICTURES['palettes/revicons.rev']))
        for change in changes:
            self.assertEqual(change[0], change[1])

    def test_padding_is_a_comment_before_the_end(self):
        png = read('tools', 'branding', 'png', 'oxtb7-16.png')
        padded = patch_stacks.pad_png(png, len(png) + 40)
        self.assertEqual(len(padded), len(png) + 40)
        self.assertTrue(padded.endswith(b'\x00\x00\x00\x00IEND\xaeB`\x82'))
        kinds = [kind for kind, _, _ in self.chunks(padded)]
        self.assertEqual(kinds[-2:], [b'tEXt', b'IEND'])
        self.assertEqual(ico.png_rgba(padded), ico.png_rgba(png))
        self.assertEqual(list(patch_stacks.pngs(b'xx' + padded + b'yy')), [padded])
        with self.assertRaises(SystemExit):
            patch_stacks.pad_png(png, len(png) + 12)

    def test_the_blending_pane_puts_back_its_own_logo(self):
        data = read('ide', 'Tools', 'Toolset', 'palettes', 'revpalette.rev')
        self.assertIn(b'  put the text of img id 46182 into img "Preview 2"\n', data)
        self.assertNotIn(b'put the cREVImageData of image "Preview 2" into image', data)
        self.assertEqual(data.count(b'\x19OXTB7 Logo Large 64px.png\x01'), 2)
        self.assertNotIn(b'Revolution Logo', data)

    def test_the_dictionarys_dark_grey_reads(self):
        # its headings and syntax while the IDE is dark: #B0B0B0 on the
        # dark pane, 6.5 to 1 (OXT Lite 7's #808080 was 3.6 to 1); light
        # keeps LiveCode's #606060
        lib = read('ide', 'Tools', 'Toolset', 'palettes', 'revdocumentationlibrary.rev')
        self.assertIn(b'   if tColor is "#606060" or tColor is "96,96,96" then\n      put "#B0B0B0" into tColor\n', lib)
        self.assertNotIn(b'#808080', lib)

        def lum(c):
            c = c / 255
            return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
        self.assertGreater((lum(0xB0) + 0.05) / (lum(0x2b) + 0.05), 6)

    def test_the_app_icon_is_the_one_replaced(self):
        # home.rev makes revgeneralicons.rev's image 210096 (lc-64.png) the
        # app icon
        home = read('ide', 'Tools', 'Toolset', 'home.rev')
        self.assertIn(b'revInternal__SetAppIcon 210096', home)
        self.assertIn(b'revInternal__SetSmallAppIcon 210096', home)
        icons = read('ide', 'Tools', 'Toolset', 'palettes', 'revgeneralicons.rev')
        self.assertEqual(icons.count(b'lc-64.png'), 1)


def luminance(rgb):
    return 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]


class Pictures(object):
    """Checks shared by the toolbar's and the Tools palette's pictures."""

    def check_every_density(self, module, folder):
        expected = set()
        for name, svg, w, h in module.pictures():
            for suffix, scale in draw_toolbar.DENSITIES:
                path = os.path.join(folder, name + suffix + '.png')
                self.assertTrue(os.path.isfile(path), path)
                width, height, rows = pixels(path)
                self.assertEqual((width, height), (w * scale, h * scale), path)
                expected.add(name + suffix + '.png')
        present = {f for f in os.listdir(folder) if f.endswith('.png')}
        self.assertEqual(present, expected)


class Toolbar(unittest.TestCase, Pictures):
    """The toolbar's pictures (tools/branding/draw_toolbar.py) and the
    library that shows them (libraries/oxtbtoolbar.livecodescript)."""

    def test_every_picture_is_there_at_each_density_and_no_other(self):
        # 1x, and 2x and 4x, which the engine takes on a denser screen
        self.assertEqual([s for s, _ in draw_toolbar.DENSITIES], ['', '@extra-high', '@ultra-high'])
        self.check_every_density(draw_toolbar, TOOLBAR)

    def test_the_pictures_are_drawn_here_and_carry_no_other_licence(self):
        # the toolbar's pictures are OXTB7's own drawings (draw_toolbar.py)
        self.assertFalse(os.path.exists(os.path.join(TOOLBAR, 'LICENSE')))

    def test_the_library_is_found_by_its_stack_name(self):
        # home.rev maps every file in libraries/ to the stack named as the
        # file without ".livecodescript" (char 1 to -16)
        first = read(TOOLBAR_LIBRARY).decode('utf-8-sig').splitlines()[0]
        self.assertEqual(first, 'script "oxtbtoolbar"')
        self.assertEqual(os.path.basename(TOOLBAR_LIBRARY)[:-15], 'oxtbtoolbar')

    def test_the_menu_bar_hands_its_toolbar_to_the_library(self):
        data = read('ide', 'Tools', 'Toolset', 'palettes', 'revmenubar.rev')
        self.assertIn(b'dispatch "oxtbToolbarSetup" to stack "oxtbToolbar"', data)
        self.assertIn(b'command oxtbToolbarSetup\n', read(TOOLBAR_LIBRARY).replace(b'\r\n', b'\n'))

    def test_every_button_the_library_names_has_all_its_pictures(self):
        toggles = set()
        buttons = []
        for entry in library_constant('kButtons').split('|'):
            button, item, toggle = entry.split(',')
            buttons.append(button)
            self.assertIn(item, draw_toolbar.ITEMS)
            states = ['', '-disabled', '-hilited' if toggle == 'true' else '-depressed']
            for state in states:
                self.assertTrue(os.path.isfile(os.path.join(TOOLBAR, item + state + '.png')), item + state)
            if toggle == 'true':
                toggles.add(item)
        self.assertEqual(toggles, draw_toolbar.TOGGLES)
        # the buttons are the toolbar's own (cButtonsList of revMenubar's card)
        data = read('ide', 'Tools', 'Toolset', 'palettes', 'revmenubar.rev')
        listed = re.search(rb'cButtonsList\x08\x01.([^\x00]*)\x00', data, re.S).group(1).decode('latin-1')
        own = re.findall(r'button "([^"]+)"', listed)
        self.assertEqual(sorted(buttons), sorted(own))
        grouped = [b for g in library_constant('kGroups').split('|') for b in g.split(',')]
        self.assertEqual(sorted(grouped), sorted(own))

    def test_disabled_pictures_are_the_same_lines_fainter(self):
        for item in draw_toolbar.ITEMS:
            normal, normal_rgb = ink(os.path.join(TOOLBAR, item + '@ultra-high.png'))
            faint, faint_rgb = ink(os.path.join(TOOLBAR, item + '-disabled@ultra-high.png'))
            # faint by opacity, not by colour, so it reads on light and dark
            self.assertLess(faint, normal * 0.6, item)
            self.assertGreater(faint, normal * 0.25, item)

    def test_pressed_and_on_pictures_are_orange_and_suppressed_ones_marked(self):
        for item in draw_toolbar.ITEMS:
            total, rgb = ink(os.path.join(TOOLBAR, item + '-depressed@ultra-high.png'))
            self.assertGreater(rgb[0], rgb[2] + 150, item)  # orange: far more red than blue
        total, rgb = ink(os.path.join(TOOLBAR, 'select-grouped-hilited@ultra-high.png'))
        self.assertGreater(rgb[0], rgb[2] + 150)
        for item in draw_toolbar.SUPPRESS:
            self.assertEqual(red_pixels(os.path.join(TOOLBAR, item + '@ultra-high.png')), 0, item)
            self.assertGreater(red_pixels(os.path.join(TOOLBAR, item + '-hilited@ultra-high.png')), 40, item)

    def test_the_icons_read_on_light_and_dark(self):
        # the grey of the lines is far from the light look's background
        # (about 241) and the dark look's (about 32)
        for item in draw_toolbar.ITEMS:
            total, rgb = ink(os.path.join(TOOLBAR, item + '@ultra-high.png'))
            self.assertTrue(80 < luminance(rgb) < 190, (item, rgb))


class ToolsPalette(unittest.TestCase, Pictures):
    """The Tools palette's pictures (tools/branding/draw_tools.py), set by
    the same library each time the palette opens."""

    def test_every_picture_is_there_at_each_density_and_no_other(self):
        self.check_every_density(draw_tools, TOOLS)

    def test_every_tool_the_library_names_has_its_two_pictures(self):
        named = set()
        for entry in library_constant('kObjectTools').split('|'):
            button, name = entry.split(',')
            named.add(int(button))
            for picture in (name, name + '-hover'):
                self.assertTrue(os.path.isfile(os.path.join(TOOLS, picture + '.png')), picture)
        for entry in library_constant('kChoiceTools').split('|'):
            button, name = entry.split(',')
            named.add(int(button))
            for picture in (name, name + '-on'):
                self.assertTrue(os.path.isfile(os.path.join(TOOLS, picture + '.png')), picture)
        for entry in library_constant('kShapeMenus').split('|'):
            button, prop, name = entry.split(',')
            self.assertIn(button, ('1587', '1850'))
            self.assertTrue(re.match(r'^c[A-Za-z]+Icon$', prop), prop)
            self.assertTrue(os.path.isfile(os.path.join(TOOLS, name + '.png')), name)
        # 22 object tools, 13 graphic and paint tools, Run and Edit twice
        self.assertEqual(len(named), 22 + 13 + 4)

    def test_each_picture_is_the_size_of_the_one_it_replaces(self):
        sizes = {name: (w, h) for name, _, w, h in draw_tools.pictures()}
        # a few the palette lays out by: its buttons do not move
        self.assertEqual(sizes['tool-button'], (34, 21))
        self.assertEqual(sizes['tool-scrollbar'], (54, 21))
        self.assertEqual(sizes['tool-run'], (20, 20))
        self.assertEqual(sizes['paint-bucket'], (16, 16))

    def test_the_palette_hands_its_pictures_to_the_library(self):
        data = read('ide', 'Tools', 'Toolset', 'palettes', 'revtools.rev')
        self.assertIn(b'   try\n      dispatch "oxtbToolsSetup" to stack "oxtbToolbar"\n   catch tError\n   end try\n'
                      b'   initializeImageTools\n', data)
        self.assertIn(b'command oxtbToolsSetup\n', read(TOOLBAR_LIBRARY).replace(b'\r\n', b'\n'))

    def test_the_palettes_own_code_is_unchanged_but_for_comments_and_the_call(self):
        old = read('tools', 'branding', 'scripts', 'tools-preopen.old.txt').replace(b'\r\n', b'\n')
        new = read('tools', 'branding', 'scripts', 'tools-preopen.new.txt').replace(b'\r\n', b'\n')

        def code(text, drop=b''):
            out = []
            for line in text.replace(drop, b'').split(b'\n'):
                line = re.sub(rb'\s*--.*$', b'', line).rstrip()
                if line.strip() and not line.strip().startswith(b'#'):
                    out.append(line)
            return out
        call = (b'   try\n      dispatch "oxtbToolsSetup" to stack "oxtbToolbar"\n   catch tError\n   end try\n')
        self.assertIn(call, new)
        self.assertEqual(code(new, call), code(old))

    def test_the_hover_and_chosen_pictures_are_orange(self):
        for name, _, w, h in draw_tools.pictures():
            if name.endswith('-hover') or name.endswith('-on'):
                total, rgb = ink(os.path.join(TOOLS, name + '@ultra-high.png'))
                self.assertGreater(rgb[0], rgb[2] + 120, name)


def hex_rgb(colour):
    return tuple(int(colour[i:i + 2], 16) for i in (1, 3, 5))


class Looks(unittest.TestCase, Pictures):
    """The toolbar looks chosen in Preferences > Appearance: each colour is
    every toolbar and Tools palette picture again with its accent
    (draw_toolbar.LOOKS), and the library knows the same looks."""

    RESOURCES = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'resources')

    def test_each_colour_has_every_picture(self):
        for name, colour in draw_toolbar.LOOKS[1:]:
            self.check_every_density(draw_beyond if name in draw_toolbar.OWN_TOOLBAR else draw_toolbar,
                                     os.path.join(self.RESOURCES, 'toolbar-' + name))
            self.check_every_density(draw_tools, os.path.join(self.RESOURCES, 'tools-' + name))

    def test_the_default_is_orange_in_the_old_folders(self):
        self.assertEqual(draw_toolbar.LOOKS[0], ('', '#FF7700'))
        self.assertEqual(draw_toolbar.ACCENT, '#FF7700')
        self.assertEqual(draw_tools.ACCENT, '#FF7700')

    def test_each_colour_is_drawn_in_its_accent(self):
        for name, colour in draw_toolbar.LOOKS[1:]:
            want = hex_rgb(colour)
            pairs = [('tools', 'draw-rectangle-on@ultra-high.png')]
            if name not in draw_toolbar.OWN_TOOLBAR:
                pairs.append(('toolbar', 'inspector-depressed@ultra-high.png'))
            for folder, picture in pairs:
                total, rgb = ink(os.path.join(self.RESOURCES, folder + '-' + name, picture))
                for got, expected in zip(rgb, want):
                    self.assertLess(abs(got - expected), 30, (name, folder, rgb, colour))

    def test_the_library_knows_the_same_looks(self):
        looks = library_constant('kLooks').split(',')
        names = library_constant('kLookNames').split('|')
        self.assertEqual(len(looks), len(names))
        self.assertEqual(looks[0], 'beyond')  # first in the menu
        # the default for anyone who has not chosen: modern, hunter green
        lib = read(TOOLBAR_LIBRARY).decode('utf-8-sig')
        self.assertIn('return "beyond-green"\n', lib.replace('\r\n', '\n'))
        self.assertIn('classic', looks)
        self.assertEqual(sorted(l for l in looks if l not in ('orange', 'classic')),
                         sorted(n for n, _ in draw_toolbar.LOOKS[1:]))
        self.assertIn('Modern: hunter green', names)
        self.assertIn('Filled: hunter green', names)

    def test_the_library_declares_its_constants_before_using_them(self):
        # a constant used above its declaration reads as its own name
        text = read(TOOLBAR_LIBRARY).decode('utf-8-sig').replace('\r\n', '\n')
        text = '\n'.join(l.split('--')[0] for l in text.split('\n'))  # code, not comments
        for m in re.finditer(r'^constant (k\w+) =', text, re.M):
            first_use = re.search(r'\b%s\b' % m.group(1), text)
            self.assertEqual(first_use.start(), m.start() + len('constant '), m.group(1))

    def test_beyonds_toolbar_is_lucide_in_beyonds_colours(self):
        folder = os.path.join(self.RESOURCES, 'toolbar-beyond')
        self.assertTrue(os.path.isfile(os.path.join(folder, 'LICENSE')))
        for item, icon in draw_beyond.ICONS.items():
            self.assertTrue(os.path.isfile(os.path.join(BRANDING, 'lucide', icon + '.svg')), icon)
        total, rgb = ink(os.path.join(folder, 'inspector@ultra-high.png'))
        for got, want in zip(rgb, hex_rgb(draw_beyond.INK)):
            self.assertLess(abs(got - want), 20)
        # A toggle that is on is drawn in Beyond's orange: count the pixels
        # of that ink, not the mean, which the light orange tile pulls pale.
        self.assertGreater(self.near(os.path.join(folder, 'errors-hilited@ultra-high.png'),
                                     draw_beyond.STYLE['hilited'][0]), 50)

    @staticmethod
    def near(path, colour):
        """how many opaque pixels of the picture are about colour"""
        w, h, rows = pixels(path)
        want = hex_rgb(colour)
        return sum(1 for row in rows for x in range(w)
                   if row[4 * x + 3] > 200
                   and sum(abs(row[4 * x + i] - want[i]) for i in range(3)) < 60)

    def test_beyonds_colours_mark_a_toggle_in_their_colour(self):
        for name, accent in draw_toolbar.BEYOND[1:]:
            folder = os.path.join(self.RESOURCES, 'toolbar-' + name)
            self.assertTrue(os.path.isfile(os.path.join(folder, 'LICENSE')), name)
            on = draw_beyond.toggle_style(accent)['hilited'][0]
            path = os.path.join(folder, 'errors-hilited@ultra-high.png')
            self.assertGreater(self.near(path, on), 50, name)
            if name != 'beyond-orange':  # else Beyond's own orange is near enough
                self.assertEqual(self.near(path, draw_beyond.STYLE['hilited'][0]), 0, name)

    def test_the_run_edit_switch_is_each_looks_colour(self):
        text = read(TOOLBAR_LIBRARY).decode('utf-8-sig').replace('\r\n', '\n')
        body = text[text.index('function oxtbTmAccent'):text.index('end oxtbTmAccent')]
        for name, accent in draw_toolbar.BEYOND[1:]:
            rgb = ','.join(str(v) for v in hex_rgb(accent))
            self.assertRegex(body, r'case "%s"\s+return "%s"' % (name, rgb))
        self.assertIn('return "%s"' % ','.join(str(v) for v in hex_rgb(draw_toolbar.BEYOND[0][1])), body)

    def test_beyonds_palette_lists_the_palettes_own_controls(self):
        rows = library_constant('kTmControls').split('|')
        self.assertEqual(len(rows), 22)
        ids = [r.split(',')[0] for r in rows]
        objects = [t.split(',')[0] for t in library_constant('kObjectTools').split('|')]
        self.assertEqual(sorted(ids), sorted(objects))

    def test_preferences_asks_the_library_for_its_menu(self):
        data = read('ide', 'Tools', 'Toolset', 'palettes', 'revpreferencesgui.rev')
        self.assertIn(b'dispatch "oxtbPrefsAppearance" to stack "oxtbToolbar"', data)
        lib = read(TOOLBAR_LIBRARY).replace(b'\r\n', b'\n')
        for handler in (b'command oxtbPrefsAppearance', b'command oxtbPrefsLookPicked',
                        b'command oxtbSetToolbarLook', b'function oxtbLook\n'):
            self.assertIn(handler, lib)


def contrast(a, b):
    """the WCAG contrast ratio of two colours (r, g, b), 0-255"""
    def lum(rgb):
        c = [v / 255.0 for v in rgb]
        c = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in c]
        return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


class DarkLooks(unittest.TestCase, Pictures):
    """The Beyond looks' pictures for the IDE's dark look: the same
    pictures in light lines (draw_beyond.py and draw_tools.py --dark),
    which the toolbar library takes while the systemAppearance is dark.
    Beyond's own slate lines were near invisible on a Mac in dark mode
    (richmond, 7.4.3)."""

    RESOURCES = Looks.RESOURCES
    # the bars they are drawn on in the dark look: home.rev's setIDETheme
    # (macOS 56,56,56; Windows 30,30,30), the Tools palette's body
    # (oxtbTmColours) and a dark GTK theme's
    BARS = [(56, 56, 56), (30, 30, 30), (30, 41, 59), (43, 43, 43)]

    def test_each_beyond_look_has_every_picture_in_the_dark(self):
        self.assertEqual([n for n, _ in draw_toolbar.dark_looks()], [n + '-dark' for n, _ in draw_toolbar.BEYOND])
        for name, _ in draw_toolbar.dark_looks():
            toolbar = os.path.join(self.RESOURCES, 'toolbar-' + name)
            self.check_every_density(draw_beyond, toolbar)
            self.assertTrue(os.path.isfile(os.path.join(toolbar, 'LICENSE')), name)
            self.check_every_density(draw_tools, os.path.join(self.RESOURCES, 'tools-' + name))
            # and the same names as its light look's, so any picture the
            # library asks for is in both
            for base in ('toolbar-', 'tools-'):
                self.assertEqual(sorted(os.listdir(os.path.join(self.RESOURCES, base + name))),
                                 sorted(os.listdir(os.path.join(self.RESOURCES, base + name[:-len('-dark')]))))

    def test_only_the_beyond_looks_have_dark_pictures(self):
        dark = sorted(f for f in os.listdir(self.RESOURCES) if f.endswith('-dark'))
        want = sorted(base + n for n, _ in draw_toolbar.dark_looks() for base in ('toolbar-', 'tools-'))
        self.assertEqual(dark, want)

    def test_the_dark_lines_read_on_every_dark_bar(self):
        for name, _ in draw_toolbar.dark_looks():
            for folder, picture in (('toolbar-', 'message-box@ultra-high.png'),
                                    ('toolbar-', 'inspector@ultra-high.png'),
                                    ('tools-', 'draw-rectangle@ultra-high.png')):
                total, rgb = ink(os.path.join(self.RESOURCES, folder + name, picture))
                for bar in self.BARS:
                    self.assertGreater(contrast(rgb, bar), 7, (name, picture, bar, rgb))
            # the light look's own lines are the ones that do not
            total, rgb = ink(os.path.join(self.RESOURCES, 'toolbar-' + name[:-5], 'message-box@ultra-high.png'))
            self.assertLess(contrast(rgb, (56, 56, 56)), 2, name)

    def test_disabled_dark_pictures_are_fainter(self):
        folder = os.path.join(self.RESOURCES, 'toolbar-beyond-green-dark')
        for item in ('group', 'edit-group', 'test'):
            normal, _ = ink(os.path.join(folder, item + '@ultra-high.png'))
            faint, _ = ink(os.path.join(folder, item + '-disabled@ultra-high.png'))
            self.assertLess(faint, normal * 0.5, item)
            self.assertGreater(faint, normal * 0.2, item)

    def test_a_toggle_that_is_on_shows_its_colour_in_the_dark(self):
        for (name, accent), (dark, _) in zip(draw_toolbar.BEYOND, draw_toolbar.dark_looks()):
            on = draw_beyond.dark_toggle_style(draw_toolbar.ACCENT if name == 'beyond' else accent)['hilited']
            path = os.path.join(self.RESOURCES, 'toolbar-' + dark, 'errors-hilited@ultra-high.png')
            self.assertGreater(Looks.near(path, on[0]), 50, dark)
            self.assertGreater(contrast(hex_rgb(on[0]), hex_rgb(on[1])), 3, dark)

    def test_the_palettes_chosen_tool_is_its_colour_lightened(self):
        for name, colour in draw_toolbar.dark_looks():
            total, rgb = ink(os.path.join(self.RESOURCES, 'tools-' + name, 'draw-rectangle-on@ultra-high.png'))
            for got, expected in zip(rgb, hex_rgb(colour)):
                self.assertLess(abs(got - expected), 30, (name, rgb, colour))

    def test_the_library_takes_them_only_while_the_ide_is_dark(self):
        text = read(TOOLBAR_LIBRARY).decode('utf-8-sig').replace('\r\n', '\n')
        body = text[text.index('function oxtbLookFolder'):text.index('end oxtbLookFolder')]
        code = '\n'.join(l.split('--')[0] for l in body.split('\n'))
        self.assertIn('if char 1 to 6 of tLook is "beyond" and oxtbIdeDark() then', code)
        self.assertIn('if there is a folder (oxtbResources() & pBase & "-" & tLook & "-dark") then '
                      'return pBase & "-" & tLook & "-dark"', code)
        # the light look's folder is still the answer otherwise
        self.assertTrue(code.rstrip().endswith('return pBase & "-" & tLook'))
        dark = text[text.index('function oxtbIdeDark'):text.index('end oxtbIdeDark')]
        self.assertIn('put (the systemAppearance is "dark") into tDark', dark)
        self.assertIn('try', dark)  # an engine without the property says light
        # asked for every picture, and on macOS and Linux the engine may
        # start a program to answer: the answer is kept a moment (asked
        # each time, a slow Haiku was still setting pictures when the IDE
        # smoke test read the toolbar)
        self.assertIn('if sIdeDarkAt is a number and abs(the milliseconds - sIdeDarkAt) < kIdeDarkKeep then return sIdeDark', dark)
        self.assertIn('put the milliseconds into sIdeDarkAt', dark)
        self.assertLessEqual(int(library_constant_number('kIdeDarkKeep')), 5000)
        # one place decides it, for the bar, the palette and the pictures
        code = '\n'.join(l.split('--')[0] for l in text.split('\n'))
        self.assertEqual(code.count('the systemAppearance'), 1)
        self.assertEqual(code.count('oxtbIdeDark()'), 3)

    def test_the_about_box_gives_each_field_its_grey(self):
        # (patch_stacks.py --check, in Names, holds the stack to the text)
        # (the scripts as patch_stacks.py reads them: a checkout on Windows
        # may have given them CRLF line ends)
        old = read('tools', 'branding', 'scripts', 'about-preopen.old.txt').replace(b'\r\n', b'\n')
        new = read('tools', 'branding', 'scripts', 'about-preopen.new.txt').replace(b'\r\n', b'\n')
        stack = read('ide', 'Tools', 'Toolset', 'palettes', 'revabout.rev')
        self.assertNotIn(old, stack)
        self.assertIn(b'   repeat for each item tField in "Copyright,displayData,Credits,Pause,Version,Edition,License"\n'
                      b'      get the effective foregroundColor of field tField of me\n'
                      b'      set the foregroundColor of field tField of me to it\n'
                      b'   end repeat\n', new)
        # what the box did before is kept, in the same order: all of it but
        # the branch for engines before 7, which never runs
        lines = [l.strip() for l in old.decode('latin-1').split('\n') if l.strip()]
        branch = lines.index('if char 1 of the version < 7 then')
        other = lines.index('else', branch)
        done = lines.index('end if', other)
        self.assertIn('about-background_legacy.png', lines[branch + 1])
        kept = lines[:branch] + lines[other + 1:done] + lines[done + 1:]
        # but the edition, copyright and title, which are OXTB7's own
        # (test_help_menu.py)
        edition = kept.index('switch revLicenseType()')
        kept = kept[:edition] + kept[kept.index('end switch', edition) + 1:]
        replaced = ('set the htmlText of field "Copyright" of me to "<p>&copy; 2000-2010 RunRev Ltd.</p>"',
                    'set the title of this stack to "About Revolution" && line 4 of the revLicenseInfo')
        now = iter(l.strip() for l in new.decode('latin-1').split('\n') if l.strip())
        for line in kept:
            if not line.startswith('local ') and line not in replaced:
                self.assertIn(line, now, line)
        # and the new lines run before the background is set and shown
        text = new.decode('latin-1')
        self.assertLess(text.index('end repeat'), text.index('setBackgroundImage tPath'))

if __name__ == '__main__':
    unittest.main()
