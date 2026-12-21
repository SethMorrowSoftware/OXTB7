"""What the pictures of the IDE's windows (tools/ci/ui_tour.py) found wrong,
as tools/branding/patch_stacks.py leaves the stacks: the toolbar's menu
widths, the Project Browser on a first start, and words of LiveCode's and
Revolution's in the windows. tests/ide/ide-windows.livecodescript and
tests/ide/resource-center.livecodescript run the same handlers with the
engine.

    python3 -m unittest discover -s tests/tools"""

import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOLSET = os.path.join(ROOT, 'ide', 'Tools', 'Toolset')
PALETTES = os.path.join(TOOLSET, 'palettes')


def stack(name):
    with open(os.path.join(PALETTES, name), 'rb') as f:
        return f.read()


def handler(data, name):
    """the text of a handler of a stack, from its first line to its end"""
    m = re.search(rb'\n(?:on|command|function) %s\b' % name.encode(), data)
    end = data.index(b'\nend %s' % name.encode(), m.start())
    return data[m.start() + 1:end]


def library(name):
    with open(os.path.join(TOOLSET, 'libraries', name), 'rb') as f:
        return f.read().replace(b'\r\n', b'\n').decode('utf-8')


class TheMenuBarTest(unittest.TestCase):

    def setUp(self):
        self.data = stack('revmenubar.rev')

    def test_its_menus_are_sized_in_its_own_group(self):
        # OXT Lite 7's read a group "Menubar" of the defaultStack, which no
        # stack has: the error stopped the Dictionary's close and the
        # Property Inspector's open on Linux and Windows
        text = handler(self.data, 'sortButtonWidths')
        self.assertIn(b'group "revMenuBar" of card 1 of stack "revMenubar"', text)
        self.assertNotIn(b'group "Menubar"', text)
        self.assertIn(b'formattedWidth of button i of tGroup', text)
        # still only where it was: macOS's menus are the system's
        self.assertIn(b'if not (the platform contains "linux" or the platform contains "win") '
                      b'then exit sortButtonWidths', text)
        self.assertEqual(self.data.count(b'on sortButtonWidths'), 1)
        self.assertIn(b'on openControl   \n   sortButtonWidths\nend openControl', self.data)

    def test_view_names_oxtb7s_ui_elements_and_answers_the_old_name(self):
        self.assertIn(b'put toggleMenuItem("OXTB7 UI Elements in Lists",', self.data)
        self.assertNotIn(b'toggleMenuItem("LiveCode', self.data)
        pick = self.data.index(b'      case "OXTB7 UI Elements in Lists"\n'
                               b'      case "LiveCode UI Elements In Lists"\n')
        self.assertLess(pick, self.data.index(b'ideShowUIElements', pick))
        self.assertNotIn(b'!cLiveCode UI Elements', self.data)

    def test_no_button_goes_to_livecodes_lessons(self):
        self.assertNotIn(b'lessons.runrev.com', self.data)
        self.assertIn(b'launch url "https://www.openxtalk.org"', self.data)


class TheProjectBrowserTest(unittest.TestCase):

    def test_it_opens_where_preferences_kept_it_only_when_there_is_a_place(self):
        data = stack('revProjectBrowser.livecode')
        text = handler(data, 'preOpenStack')
        self.assertNotIn(b'set the rect of me to the cProjectBrowserRect', text)
        guard = text.index(b'   get the cProjectBrowserRect of stack "revPreferences"\n'
                           b'   if it is a rect then set the rect of me to it\n')
        # and goes on to register for the IDE's messages
        self.assertLess(guard, text.index(b'registerForMessages'))
        self.assertTrue(text.rstrip().endswith(b'registerForMessages'))


class WordsTest(unittest.TestCase):

    def test_the_script_editor_help_menu_has_about_oxtb7(self):
        data = stack('revscripteditor.rev')
        self.assertNotIn(b'About LiveCode', data)
        self.assertEqual(data.count(b'About OXTB7'), 3)
        self.assertIn(b'      case "About OXTB7"', data)

    def test_no_window_says_revolution_or_livecode_does_this(self):
        for name, words in (
                ('revpreferencesgui.rev', [b'Revolution will try to load QuickTime']),
                ('revstandalonesettings.rev', [b'Revolution paint brushes', b'Revolution print and page',
                                               b'have Revolution write the PLIST', b'the LiveCode Haiku standalone']),
                ('revapplicationoverview.rev', [b'C:/Projects/LiveCode'])):
            data = stack(name)
            for word in words:
                self.assertNotIn(word, data, name)
        self.assertIn(b'OXTB7 will try to load QuickTime on startup.', stack('revpreferencesgui.rev'))
        data = stack('revstandalonesettings.rev')
        for word in (b'OXTB7 paint brushes.', b'OXTB7 print and page setup dialog stacks',
                     b'have OXTB7 write the PLIST file for you'):
            self.assertIn(word, data)
        self.assertEqual(data.count(b'the OXTB7 Haiku standalone needs:'), 2)


class TheResourceCenterTest(unittest.TestCase):

    def test_its_pages_get_oxtb7s_words_when_it_opens(self):
        data = stack('revresourcecenter.rev')
        text = handler(data, 'preOpenStack')
        self.assertIn(b'   try\n      dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"\n   end try\n', text)
        # before it locks messages and sizes itself, as before
        self.assertLess(text.index(b'oxtbResourceCenterSetup'), text.index(b'   lock messages\n   local tWidth\n'))

    def test_a_first_start_opens_on_getting_started(self):
        # the setup runs after the preferences are loaded and before the
        # stack reads the page and the list's hilite from them
        text = handler(stack('revresourcecenter.rev'), 'preOpenStack')
        setup = text.index(b'oxtbResourceCenterSetup')
        self.assertLess(text.index(b'   prefLoad\n'), setup)
        self.assertLess(setup, text.index(b'put prefGet("resourceTree") into tState'))
        self.assertLess(setup, text.index(b'put prefGet("lastCard") into tCard'))
        lib = library('oxtbhelp.livecodescript')
        start = lib.index('command oxtbResourceCenterSetup')
        body = lib[start:lib.index('end oxtbResourceCenterSetup', start)]
        self.assertIn('if revDocumentationPrefGet("lastCard") is empty and '
                      'revDocumentationPrefGet("resourceTree") is empty then', body)
        self.assertIn('revDocumentationPrefSet "lastCard", kRcFirstCard', body)
        self.assertIn('constant kRcFirstCard = "GettingStarted"', lib)
        # the list's id of Getting Started: its branch's name and two other
        # lines, as setGettingStartedBranch gives them
        self.assertIn('constant kRcFirstBranch = "Getting Started0"', lib)
        self.assertIn(b'put urlEncode("0" & return & "false" & return & "Getting Started" & return & 0 & return & "")',
                      stack('revresourcecenter.rev'))
        self.assertIn(b'return base64Encode(md5digest(line 3 of pBranchDetails & line 4 of pBranchDetails & '
                      b'line 5 of pBranchDetails))', stack('revresourcecenter.rev'))

    def test_its_links_go_to_openxtalk_org(self):
        data = stack('revresourcecenter.rev')
        self.assertNotIn(b'lessons.runrev.com', data)
        self.assertEqual(data.count(b'https://www.openxtalk.org'), 4)

    def test_the_library_gives_each_page_its_words(self):
        text = library('oxtbhelp.livecodescript')
        self.assertIn('command oxtbResourceCenterSetup', text)
        self.assertIn('constant kRcGettingStartedField = 563246', text)
        self.assertIn('constant kRcUserGuideField = 779515', text)
        start = text.index('function oxtbResourceCenterWords')
        words = text[start:text.index('end oxtbResourceCenterWords', start)]
        for word in ('LiveCode', 'Revolution', 'RunRev', 'Lessons Portal'):
            self.assertNotIn(word, words)
        self.assertIn('OpenXTalk', words)
        # the fields it sets are the pages' own
        data = stack('revresourcecenter.rev')
        for card in (b'GettingStarted', b'UserGuide'):
            self.assertIn(card, data)


if __name__ == '__main__':
    unittest.main()
