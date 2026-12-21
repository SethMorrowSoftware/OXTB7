"""What the standalone builder makes of a stack's own words.

The builder (revsaveasstandalone) ran sh commands with a standalone's
name and its folders between single quotes. A name with an apostrophe
("Bob's Game") broke them: on SteamOS the standalone got no lib/ folder,
on macOS its Info.plist no name or identifier. A name with a quote and a
command after it ran that command on the machine that built it, and one
with $( ) or backquotes ran it each time the SteamOS launcher started.
Each such word now goes through revShellWord, which quotes it whatever it
holds; a plain one is quoted as before.

With no organisation in Preferences, the Mac bundle identifier was
"com..<name>", which has an empty part, and the copyright notices had two
spaces after the year (revsblibrary). With one, both are as before.

The Standalone Settings say macOS where they said OS X and MacOSX, and the
window's title names the pane by its tab's label (the front script's
oxtbStandaloneNames; patch_stacks.py). The names a stack's settings keep
and the builder reads are as they were.

The Windows pane's "Enable Hi-DPI scaling" box showed whatever it was
last left at, for every stack: its preOpenCard read the stack's setting
and never showed it. It is now ticked when the builder would make the
standalone Hi-DPI aware (the setting is empty or true), as the builder
decides. Its "Hi-DPI support" heading was left out of the pane's
headings' font, and was drawn larger than "UAC Execution Level" beside
it (patch_stacks.py, settings-windows-hidpi).

The BSD, SteamOS and Haiku panes (OXT Lite 7's) had no "Build for:"
before their targets, and on Linux the BSD and Haiku panes showed nothing
to tick, as the download has no engine for them, with no word why. The
front script's oxtbStandaloneTargets gives them the Linux pane's label,
and a note while a pane shows no target.

The engine-run check is tests/ide/standalone-builder.livecodescript, run
by tools/ci/ide_checks.py: each name through sh, the defaults, the
labels, and the Windows pane opened for stacks with each setting.
"""
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIBRARIES = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'libraries')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'branding'))
import patch_stacks  # noqa: E402


def text(*parts):
    with open(os.path.join(*parts), 'rb') as f:
        return f.read().replace(b'\r\n', b'\n').decode('utf-8')


def handler(src, name):
    start = re.search(r'^(?:private )?(?:on|command|function) %s\b' % name, src, re.M).start()
    return src[start:src.index('end %s' % name, start)]


class ShellWords(unittest.TestCase):
    def setUp(self):
        self.src = text(LIBRARIES, 'revsaveasstandalone.livecodescript')

    def test_a_word_is_quoted_whatever_it_holds(self):
        word = handler(self.src, 'revShellWord')
        self.assertIn('function revShellWord pText\n', word)
        self.assertIn('replace "\'" with "\'\\\'\'" in pText\n', word)
        self.assertIn('return "\'" & pText & "\'"\n', word)

    def test_no_command_puts_a_word_between_quotes_itself(self):
        # every shell( with a variable in it goes through revShellWord
        for line in self.src.splitlines():
            if 'shell(' not in line or line.lstrip().startswith('--'):
                continue
            if 'merge(' in line:
                continue  # the iOS builder's, which escapes its own
            self.assertNotRegex(line, r'\'" & ', line)
            self.assertNotRegex(line, r'& "\'', line)

    def test_each_builder_command_quotes_its_words(self):
        for command in (
                'get shell("cp -r " & revShellWord(tRuntimeLibDir) && revShellWord(tStandaloneLibDir))',
                'get shell("chmod -R a+rX " & revShellWord(tStandaloneLibDir))',
                'get shell("mv " & revShellWord(tWrapperPath) && revShellWord(tRealBinary))',
                'get shell("chmod +x " & revShellWord(tWrapperPath))',
                'get shell("plutil -replace CFBundleName -string " & revShellWord(sStandaloneSettingsA["name"])'
                ' && revShellWord(tAppBundlePath & "/Info.plist"))',
                'get shell("plutil -replace CFBundleIdentifier -string " & revShellWord(sStandaloneSettingsA["OSX,identifier"])'
                ' && revShellWord(tAppBundlePath & "/Info.plist"))',
                'get shell("cp " & revShellWord(tBinaryPath) && "/tmp/lc_sign_tmp 2>&1")'):
            self.assertIn(command, self.src)

    def test_the_steamos_launcher_quotes_the_binarys_name(self):
        steamos = handler(self.src, 'revCopySteamOSLibs')
        self.assertIn('put lf & "BIN=" & quote & "$DIR" & quote & "/" & revShellWord(tBinaryName & ".bin") after tWrapperScript',
                      steamos)
        self.assertNotIn('"$DIR/" & tBinaryName', steamos)


class Defaults(unittest.TestCase):
    def setUp(self):
        self.src = text(LIBRARIES, 'revsblibrary.livecodescript')

    def test_the_defaults_come_from_the_two_functions(self):
        defaults = handler(self.src, 'revDefaultStandaloneSettings')
        self.assertIn('put revDefaultCopyright(item 1 of it, tOrganisation) into tStandaloneSettingsA["OSX,copyright"]', defaults)
        self.assertIn('put revDefaultIdentifier(tOrganisation, tStandaloneSettingsA["name"]) into tStandaloneSettingsA["OSX,identifier"]',
                      defaults)
        self.assertIn('put revDefaultCopyright(item 1 of it, tOrganisation) into tStandaloneSettingsA["Windows,LegalCopyright"]',
                      defaults)
        self.assertNotIn('"com."&', defaults)

    def test_with_an_organisation_they_are_as_before(self):
        identifier = handler(self.src, 'revDefaultIdentifier')
        self.assertIn('put "com" into tIdentifier', identifier)
        self.assertIn('if pOrganisation is not empty then put "." & pOrganisation after tIdentifier', identifier)
        self.assertIn('put "." & replaceText(toLower(pName)," ","") after tIdentifier', identifier)
        copyright = handler(self.src, 'revDefaultCopyright')
        self.assertIn('if pOrganisation is empty then return pYear && "All rights reserved worldwide"', copyright)
        self.assertIn('return pYear && pOrganisation && "All rights reserved worldwide"', copyright)


class MacNames(unittest.TestCase):
    def test_the_front_script_names_macos_as_the_settings_open(self):
        src = text(LIBRARIES, 'revfrontscriptlibrary.livecodescript')
        pre = handler(src, 'preOpenStack')
        self.assertIn('oxtbStandaloneNames the long id of the target', pre)
        names = handler(src, 'oxtbStandaloneNames')
        self.assertIn('the short name of pTarget is not "revStandaloneSettings" then exit oxtbStandaloneNames', names)
        self.assertIn('the effective filename of pTarget begins with revEnvironmentToolsetPath() & slash', names)
        self.assertIn('set the label of button "OS X" of tTabs to "macOS"', names)
        self.assertIn('set the label of button tName of tCard to "macOS" && word 2 of tName', names)
        self.assertNotIn('set the name', names)
        self.assertIn('constant kOxtbMacTargets = "MacOSX PowerPC-32,MacOSX x86-32,MacOSX x86-64,MacOSX arm64"', src)

    def test_the_title_names_the_pane_by_its_label(self):
        changes = dict((old, new) for old, new, count in patch_stacks.PATCHES['palettes/revstandalonesettings.rev'])
        self.assertEqual(changes[b'& " - "&(the short name of the target)\n'].rstrip(b' \n'),
                         b'& " - "&(the label of the target)')
        old = b'&" - "&the short name of the current card of stack "revStandaloneSettings"\n'
        self.assertEqual(changes[old].rstrip(b' \n'), b'&" - "&the label of btn (the short name of this cd of me) of me')
        for old, new in changes.items():
            self.assertEqual(len(old), len(new))
        stack = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'palettes', 'revstandalonesettings.rev')
        with open(stack, 'rb') as f:
            data = f.read()
        # (assertTrue: a failing assertIn would print the whole stack)
        self.assertTrue(b'& " - "&(the label of the target)' in data)
        self.assertTrue(b'&" - "&the label of btn (the short name of this cd of me) of me' in data)
        self.assertFalse(b'& " - "&(the short name of the target)\n' in data)


class WindowsPane(unittest.TestCase):
    STACK = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'palettes', 'revstandalonesettings.rev')

    def setUp(self):
        with open(self.STACK, 'rb') as f:
            self.data = f.read()
        self.old = patch_stacks.read(os.path.join(patch_stacks.HERE, 'scripts', 'settings-windows-hidpi.old.txt'))
        self.new = patch_stacks.read(os.path.join(patch_stacks.HERE, 'scripts', 'settings-windows-hidpi.new.txt'))

    def test_the_change_is_listed_and_made(self):
        self.assertIn(('settings-windows-hidpi.old.txt', 'settings-windows-hidpi.new.txt'),
                      patch_stacks.REGIONS['palettes/revstandalonesettings.rev'])
        made = patch_stacks.padded(self.old, self.new)
        self.assertEqual(len(made), len(self.old))
        # (assertTrue: a failing assertIn would print the whole stack)
        self.assertTrue(made in self.data)
        self.assertFalse(self.old in self.data)

    def test_the_box_shows_the_stacks_setting_as_the_builder_reads_it(self):
        new = self.new.decode('ascii')
        self.assertIn('put tStandaloneSettingsA["Windows,usePixelScaling"] into tUsePixelScaling\n'
                      '   if tUsePixelScaling is empty then put true into tUsePixelScaling\n'
                      '   set the hilite of button "usePixelScaling" to tUsePixelScaling is true\n', new)
        # the builder's own rule, which this matches
        builder = text(LIBRARIES, 'revsaveasstandalone.livecodescript')
        self.assertIn('if sStandaloneSettingsA["Windows,usePixelScaling"] is empty or '
                      'sStandaloneSettingsA["Windows,usePixelScaling"] is true then', builder)
        # and the box still writes the setting when clicked
        self.assertTrue(b'set the cRevStandaloneSettings["Windows,usePixelScaling"] of stack the cRevTargetStack '
                        b'of this stack to the hilite of me' in self.data)

    def test_every_heading_is_in_the_panes_font(self):
        new = self.new.decode('ascii')
        self.assertIn('repeat for each item tLabelFieldName in "Icon Label,Version Label,UAC Label,HiDPI Label"\n', new)
        self.assertIn('revFontApplySystemStyle the long id of field tLabelFieldName of me, empty, "bold"\n', new)

    def test_nothing_else_changes(self):
        old = [line for line in self.old.decode('ascii').split('\n') if line.strip()]
        new = [line for line in self.new.decode('ascii').split('\n') if line.strip()]
        gone = [line for line in old if line not in new]
        self.assertEqual(gone, ['   # OK-2009-09-25: Attempting to make the fonts consistent for the label fields',
                                '   repeat for each item tLabelFieldName in "Icon Label,Version Label,UAC Label"'])
        added = [line for line in new if line not in old]
        self.assertEqual(added, ['   set the hilite of button "usePixelScaling" to tUsePixelScaling is true',
                                 '   repeat for each item tLabelFieldName in "Icon Label,Version Label,UAC Label,HiDPI Label"'])


class TargetPanes(unittest.TestCase):
    def setUp(self):
        self.front = text(LIBRARIES, 'revfrontscriptlibrary.livecodescript')
        self.body = handler(self.front, 'oxtbStandaloneTargets')

    def test_it_runs_once_the_card_is_open_before_its_labels_are_fitted(self):
        pending = handler(self.front, 'oxtbFitPendingLabels')
        self.assertIn('      try\n         if there is a tTarget then oxtbStandaloneTargets tTarget\n      end try\n', pending)
        self.assertLess(pending.index('oxtbStandaloneTargets'), pending.index('oxtbFitLabels tTarget'))
        # queued only for the IDE's own windows, the Standalone Settings among them
        self.assertIn('constant kOxtbFitStacks = "revStandaloneSettings,', self.front)

    def test_only_the_toolsets_three_panes(self):
        self.assertIn('constant kOxtbTargetPanes = "BSD,SteamOS,Haiku"', self.front)
        self.assertIn('constant kOxtbTargetPlatforms = "FreeBSD,SteamOS,Haiku"', self.front)
        self.assertIn('the short name of tStack is not "revStandaloneSettings" then exit oxtbStandaloneTargets', self.body)
        self.assertIn('if not (the effective filename of tStack begins with revEnvironmentToolsetPath() & slash) then exit oxtbStandaloneTargets', self.body)
        self.assertIn('if tPane is not among the items of kOxtbTargetPanes then exit oxtbStandaloneTargets', self.body)

    def test_the_label_is_the_linux_panes(self):
        self.assertIn('put the long id of field "Label Field" of group "Flavors" of card "UNIX" of tStack into tModel', self.body)
        self.assertIn('   if the text of tLabel is empty then\n'
                      '      set the margins of tLabel to the margins of tModel\n'
                      '      set the textAlign of tLabel to the textAlign of tModel\n'
                      '      set the text of tLabel to the text of tModel\n', self.body)

    def test_a_note_only_while_no_target_is_shown(self):
        self.assertIn('if the visible of button i of tGroup then put true into tShown', self.body)
        self.assertIn('set the visible of tNote to not tShown', self.body)
        self.assertIn('"This download has no engine to build for" && tPlatform', self.body)
        # the User Guide's heading it names
        guide = text(ROOT, 'ide', 'Tools', 'Documentation', 'guide', 'user-guide.md')
        self.assertIn('\n## Making an application\n', guide)
        self.assertIn('OXTB7-runtimes.zip', guide)

    def test_in_memory_only(self):
        for name in ('oxtbStandaloneTargets', 'oxtbStandaloneField'):
            self.assertNotIn('save', handler(self.front, name))
        field = handler(self.front, 'oxtbStandaloneField')
        self.assertIn('lock messages', field)
        self.assertIn('set the lockText of tField to true', field)



if __name__ == '__main__':
    unittest.main()
