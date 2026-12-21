"""The Help menu and the About box, OXTB7's own (OpenXTalk Beyond 7).

The menu is built and answered by libraries/oxtbhelp.livecodescript, which
the menu bar's buildHelpMenu and its button "Help" call
(tools/branding/patch_stacks.py); the About box's title, edition and
copyright line are OXTB7's; Help > License opens a licence that carries
the contributors' additional term. tests/ide/help-menu.livecodescript
runs the menu and the About box with the engine; this holds the files.
"""
import hashlib
import os
import re
import subprocess
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOLS = os.path.join(ROOT, 'ide', 'Tools')
TOOLSET = os.path.join(TOOLS, 'Toolset')
LIBRARY = os.path.join(TOOLSET, 'libraries', 'oxtbhelp.livecodescript')
SCRIPTS = os.path.join(ROOT, 'tools', 'branding', 'scripts')
REPOSITORY = 'https://github.com/SethMorrowSoftware/OXTB7'
# ide/Tools/License Agreement.txt as OXT Lite 7 shipped it (LiveCode
# 7.1.4's: the GPLv3 with LiveCode Ltd's exception, Mac line ends)
LICENCE_AS_SHIPPED = '33b8de1a34068d29187a51a50ea4d6b2bb3f1e657fa20c384814392ec164e11c'


def read(path):
    with open(path, 'rb') as f:
        return f.read()


def library():
    return read(LIBRARY).decode('utf-8')


def menu_lines():
    """The items oxtbHelpMenu puts in the menu, in order, from its source."""
    text = library()
    body = text[text.index('function oxtbHelpMenu\n'):text.index('end oxtbHelpMenu')]
    return re.findall(r'put "([^"]+)"', body)


class TheMenu(unittest.TestCase):

    def test_the_library_is_a_script_only_stack_home_finds_by_its_name(self):
        # Home maps every file in libraries/ to the stack named as the file
        # is, less ".livecodescript"; the menu bar sends to stack "oxtbHelp"
        self.assertTrue(library().startswith('script "oxtbhelp"\n'))

    def test_about_oxtb7_is_the_last_item(self):
        # on macOS the engine takes the Help menu's item that begins with
        # "About" for the application menu's About, and hides the line above
        lines = menu_lines()
        self.assertEqual(lines[-1], 'About OXTB7/|About')
        self.assertEqual(lines[-2], '-')
        self.assertEqual([line for line in lines if line.startswith('About')], ['About OXTB7/|About'])

    def test_every_item_has_a_tag_the_library_answers(self):
        text = library()
        action = text[text.index('function oxtbHelpAction'):text.index('end oxtbHelpAction')]
        for line in menu_lines():
            if line == '-':
                continue
            self.assertIn('/|', line)
            tag = line.split('|')[-1]
            self.assertIn('case "%s"' % tag, action, tag)

    def test_its_pages_are_oxtb7s_and_the_communitys(self):
        text = library()
        for url in re.findall(r'"(https?://[^"]+)"', text):
            self.assertTrue(url.startswith('https://'), url)
            self.assertNotIn('livecode.com', url)
            self.assertNotIn('runrev', url)
        self.assertIn('constant kRepository = "%s"' % REPOSITORY, text)
        self.assertIn('kRepository & "/releases"', text)
        self.assertIn('kRepository & "/issues"', text)
        self.assertIn('constant kForums = "https://www.openxtalk.org/forum/"', text)

    def test_the_files_it_opens_ship_with_the_ide(self):
        for path in (os.path.join(TOOLS, 'Documentation', 'guide', 'index.html'),
                     os.path.join(TOOLS, 'Documentation', 'pdf', 'the IDE User Guide.pdf'),
                     os.path.join(TOOLS, 'Release Notes.pdf'),
                     os.path.join(TOOLS, 'License Agreement.txt'),
                     os.path.join(TOOLSET, 'updates', 'oxtUpdater.livecodescript')):
            self.assertTrue(os.path.isfile(path), path)

    def test_the_menu_bar_hands_the_menu_to_the_library(self):
        stack = read(os.path.join(TOOLSET, 'palettes', 'revmenubar.rev'))
        self.assertIn(b'send "oxtbHelpBuildMenu" to stack "oxtbHelp"', stack)
        self.assertIn(b'dispatch "oxtbHelpMenuPick" to stack "oxtbHelp" with pWhich', stack)
        # plugins and the updater keep their hooks
        self.assertIn(b'set the text of button "help" of stack "revMenuBar" to modifyMenu("Help", tHelp)', stack)
        self.assertIn(b'if dispatchMenuPick("Help", pWhich) then', stack)
        # LiveCode 7.1.4's and OXT Lite 7's items are gone from the stack
        self.assertFalse(b'put "More Information..." & return after tHelp' in stack)
        self.assertFalse(b'http://livecode.com/links/livecode/beginners-course' in stack)

    def test_the_updater_leaves_oxtb7s_menu_as_it_is(self):
        updater = read(os.path.join(TOOLSET, 'updates', 'oxtUpdater.livecodescript')).decode('utf-8')
        self.assertIn('if pMenuName is "Help" and "/|oxtCheckForUpdates" is not in pMenu then', updater)
        self.assertIn('"Check for Updates/|oxtCheckForUpdates"', library())

    def test_the_updaters_words_say_oxtb7(self):
        updater = read(os.path.join(TOOLSET, 'updates', 'oxtUpdater.livecodescript')).decode('utf-8')
        self.assertNotIn('OpenXTalk Update', updater)
        self.assertNotIn('The OpenXTalk toolset is up to date', updater)
        self.assertIn('constant kOxtDialogTitle = "OXTB7 Update"', updater)
        self.assertIn('answer "OXTB7\'s IDE is up to date (build" && tLocalVer & ")." with "OK"', updater)
        # the dialog shipped in updates/ keeps its saved title: each showing
        # sets OXTB7's
        show = updater[updater.index('private command oxtShowDialog'):updater.index('end oxtShowDialog')]
        self.assertIn('set the title of stack "oxtUpdateDialog" to kOxtDialogTitle', show)

    def test_the_stacks_are_patched(self):
        script = os.path.join(ROOT, 'tools', 'branding', 'patch_stacks.py')
        self.assertEqual(subprocess.call([sys.executable, script, '--check']), 0)


class TheAboutBox(unittest.TestCase):

    def test_its_title_edition_and_copyright_are_oxtb7s(self):
        about = read(os.path.join(TOOLSET, 'palettes', 'revabout.rev'))
        self.assertIn(b'set the title of this stack to "About OXTB7"', about)
        self.assertIn(b'put "OpenXTalk Beyond 7" into field "Edition"', about)
        self.assertIn(b'&copy; LiveCode Ltd. and the OXTB7 contributors', about)
        # (the field's saved text still says RunRev; preOpenStack replaces it)
        self.assertFalse(b'to "<p>&copy; 2000-2010 RunRev Ltd.</p>"' in about)
        self.assertFalse(b'"About Revolution" && line 4 of the revLicenseInfo' in about)
        # openCard no longer puts "About" back as the title
        self.assertFalse(b'set the title of this stack to "About"\n' in about)

    def test_the_pause_hint_is_below_the_copyright_line(self):
        # "Double-click to pause" (shown while the mouse is on the credits)
        # was on the copyright line's last pixels: 289 to 309 against 275
        # to 295
        about = read(os.path.join(TOOLSET, 'palettes', 'revabout.rev'))
        self.assertIn(b'set the rect of field "Copyright" of me to 26,275,390,295\n'
                      b'   set the rect of field "Pause" of me to 179,297,343,317\n', about)

    def test_the_new_handlers_are_in_the_patch_scripts(self):
        for name in ('menubar-help-build', 'menubar-help-pick', 'about-open-card'):
            for side in ('old', 'new'):
                self.assertTrue(os.path.isfile(os.path.join(SCRIPTS, '%s.%s.txt' % (name, side))), name)


class TheLicence(unittest.TestCase):

    def test_help_license_carries_the_additional_term(self):
        shipped = read(os.path.join(TOOLS, 'License Agreement.txt'))
        terms = read(os.path.join(ROOT, 'ADDITIONAL-TERMS.md')).replace(b'\r\n', b'\n').replace(b'\n', b'\r')
        rule = b'\r' + b'=' * 72 + b'\r'
        self.assertEqual(shipped.count(rule), 1)
        before, after = shipped.split(rule)
        # the GPL and LiveCode Ltd's exception first, as OXT Lite 7 shipped
        # them (LiveCode 7.1.4's text), then the term, word for word: a
        # change to ADDITIONAL-TERMS.md must be made here too
        self.assertEqual(hashlib.sha256(before + b'\r').hexdigest(), LICENCE_AS_SHIPPED)
        self.assertIn(b'GNU GENERAL PUBLIC LICENSE', before)
        self.assertTrue(after.endswith(terms), 'ide/Tools/License Agreement.txt must end with ADDITIONAL-TERMS.md')
        self.assertIn(b'OXTB7 (OpenXTalk Beyond 7): the additional term of its contributors', after)

    def test_it_keeps_its_mac_line_endings(self):
        # as LiveCode 7.1.4 shipped it; the installer reads it as it is
        self.assertNotIn(b'\n', read(os.path.join(TOOLS, 'License Agreement.txt')))


if __name__ == '__main__':
    unittest.main()
