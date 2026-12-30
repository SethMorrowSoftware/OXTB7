"""What the pictures of the IDE's windows (tools/ci/ui_tour.py) found wrong,
as tools/branding/patch_stacks.py leaves the stacks: the toolbar's menu
widths, the Project Browser on a first start and its colours, the Script
Editor's menus and docs pane, and words of LiveCode's and Revolution's in
the windows, labels Linux's and Windows' fonts cut off, and the IDE's
messages in the Message Watcher. tests/ide/ide-windows.livecodescript,
resource-center.livecodescript, fit-labels.livecodescript and
message-watcher.livecodescript run the same handlers with the engine.

    python3 -m unittest discover -s tests/tools"""

import os
import re
import sys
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

    def test_it_colours_itself_as_it_opens(self):
        # it opened in the light colours it was saved in, whatever the
        # IDE's: only ideMessageRecolor, a change while it was open, sent
        # its reColorStack
        data = stack('revProjectBrowser.livecode')
        text = handler(data, 'preOpenStack')
        recolour = text.index(b'   if it is a rect then set the rect of me to it\n   reColorStack\n')
        self.assertLess(recolour, text.index(b'registerForMessages'))
        self.assertTrue(re.search(rb'\non reColorStack\b', data))


class WordsTest(unittest.TestCase):

    def test_the_script_editor_help_menu_has_about_oxtb7(self):
        data = stack('revscripteditor.rev')
        self.assertNotIn(b'About LiveCode', data)
        # as built and as saved; the choice goes to OXTB7's Help library,
        # which answers it (tests/tools/test_user_guide.py)
        self.assertEqual(data.count(b'About OXTB7'), 2)
        self.assertIn(b'dispatch "oxtbHelpMenuPick" to stack "oxtbHelp" with pItemName', data)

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


class ThePreferencesTest(unittest.TestCase):

    def setUp(self):
        self.data = stack('revpreferencesgui.rev')

    def test_a_first_starts_updates_pane_opens(self):
        # OXT Lite 7's set each checkbox's hilite to a setting not set yet
        # (empty) on a first start: the error stopped the Updates card's
        # preOpenCard. It now reads none of them: it hides the four
        # (ThePreferencesTest2)
        self.assertFalse(b'to the cNotifyMeOfStableReleases of stack "revPreferences"\n' in self.data)
        self.assertFalse(b'to the cNotifyMeOfStableReleases of stack "revPreferences" is true\n' in self.data)
        self.assertEqual(self.data.count(b'hide button ("Notify me of" && tKind && "releases") of cd "Updates"\n'), 1)

    def test_its_words_say_oxtb7(self):
        # (but the address of OXT Lite 7's legacy database drivers)
        self.assertEqual(self.data.count(b'OXTL'), self.data.count(b'/OXTL7-updates/'))
        # (a saved HTML copy of an old script keeps its words: &quot;)
        for word in (b"OXTB ", b"OXTB'", b'require Revolution to be restarted"', b'Revolution has been restarted',
                     b'in the Revolution IDE', b'contols', b'Would you to'):
            self.assertNotIn(word, self.data, word)
        for word in (b"Display and manipulate OXTB7's windows in the Application Browser and other lists",
                     b"contextual menus in OXTB7's windows", b"Script keypress also works in OXTB7's windows",
                     b'OXTB7 UI elements appear in stack lists', b"In OXTB7's windows", b'OXTB7 property name',
                     b'answer warning "OXTB7 must be restarted to complete this change."',
                     b'statusSet "Restart OXTB7 to complete change"',
                     b'Some settings have changed which require OXTB7 to be restarted"',
                     b'will not take effect until OXTB7 has been restarted.',
                     b'Keep the file version of stacks saved in a legacy format', b'Sizes of new objects:',
                     b'Progress bar (Mac):', b'Scrollbar (Mac):'):
            self.assertIn(word, self.data, word)
        # a right-aligned label is padded before its words, where spaces
        # show as nothing; the others after them
        self.assertIn(b' ' * 10 + b'Links in docs:', self.data)
        self.assertEqual(self.data.count(b'Handlers:    '), 2)
        self.assertEqual(self.data.count(b'Colors:      '), 2)
        for word in (b'Documentation Hypertext:', b'Handler List:', b'Colorization:', b'(MacOS):'):
            self.assertNotIn(word, self.data, word)
        self.assertEqual(self.data.count(b'To deploy to iOS, OXTB7 needs to know'), 2)
        self.assertEqual(self.data.count(b'To deploy to Android, OXTB7 needs to know'), 2)
        self.assertEqual(self.data.count(b'Sort order of controls in the Project Browser'), 2)

    def test_the_file_association_dialog_says_oxtb7(self):
        data = stack(os.path.join('..', 'home.rev'))
        self.assertIn(b'Associate OXTB7 Files', data)
        self.assertEqual(data.count(b'OXTB7 files (those with extension .oxtstack, .oxtscript, .livecode, '
                                    b'.livecodescript and .rev) are not associated with this version. '
                                    b'Would you like to make this association?'), 2)
        # (OXTL stays where it names OXT Lite 7's preferences and folder,
        # which OXTB7 carries over)
        self.assertNotIn(b'OXTL File Associations', data)
        self.assertNotIn(b'OXTL files (', data)

    def test_the_looks_have_no_oxt_lite_name(self):
        text = library('oxtbtoolbar.livecodescript')
        names = re.search(r'^constant kLookNames = "([^"]*)"', text, re.M).group(1)
        self.assertNotIn('OXT Lite', names)
        self.assertTrue(names.endswith('|Classic'))
        # preferences keep a look by its id, not its name
        looks = re.search(r'^constant kLooks = "([^"]*)"', text, re.M).group(1)
        self.assertEqual(len(looks.split(',')), len(names.split('|')))
        self.assertTrue(looks.endswith(',classic'))


def scheme_lines(region):
    """the lines a scheme's literal of seColorizationLoadScheme puts, by
    its case"""
    out = {}
    for case in re.finditer(rb'case "([^"]+)"\n(.*?)\n\s*break', region, re.S):
        out[case.group(1)] = re.findall(rb'"((?:group|class|keyword) [^"]+)"', case.group(2))
    return out


class TheScriptEditorTest(unittest.TestCase):

    def setUp(self):
        self.data = stack('revscripteditor.rev')
        # (kept with LF; a Windows checkout may give CRLF, as
        # patch_stacks.read() allows)
        with open(os.path.join(ROOT, 'tools', 'branding', 'scripts', 'se-colorization-schemes.old.txt'), 'rb') as f:
            self.old = f.read().replace(b'\r\n', b'\n')
        with open(os.path.join(ROOT, 'tools', 'branding', 'scripts', 'se-colorization-schemes.new.txt'), 'rb') as f:
            self.new = f.read().replace(b'\r\n', b'\n')

    def test_its_colours_are_made_to_read_on_a_dark_field(self):
        self.assertEqual(self.data.count(b'command seForDark @pArray'), 1)
        init = handler(self.data, 'seColorizationInit')
        self.assertIn(b'colorizationBuildSettings sePrefGet("colorization,config"), sColorizationClasses, '
                      b'sColorizationKeywords\n  seForDark sColorizationClasses\n  seForDark sColorizationKeywords', init)
        dark = handler(self.data, 'seForDark')
        # only while the IDE is dark and the user chose no background
        self.assertIn(b'if sePrefGet("editor,backgroundcolor") is empty and the systemAppearance is "dark" then', dark)
        # only RGB colours: a colour by name or in hex is left as it is
        self.assertIn(b'k ends with "color" and the number of items of it is 3 and it is a color and', dark)
        # HTML (revSEColorize) is coloured as before
        self.assertNotIn(b'seForDark', handler(self.data, 'revSEColorize'))

    def test_no_colorization_is_livecodes_scheme(self):
        old = scheme_lines(self.old)[b'no colorization']
        self.assertEqual(len(old), 26)
        made = []
        for line in re.findall(rb'"((?:group|class|keyword) [^"]+)"', self.new.split(b'case "no colorization"')[1]
                               .split(b'break')[0]):
            words = line.split()
            made += [words[0] + b' ' + w + b' none 0,0,0' for w in words[1:]]
        self.assertEqual(made, old)

    def test_only_the_last_scheme_is_rewritten(self):
        # the region is the scheme handler's last case and its end; the
        # other schemes are before it, as they were
        self.assertTrue(self.old.startswith(b'      case "no colorization"\n'))
        self.assertTrue(self.new.startswith(b'      case "no colorization"\n'))
        end = b'         break\n   end switch\nend seColorizationLoadScheme\n'
        self.assertTrue(self.old.endswith(end.rstrip(b'\n')))
        self.assertEqual(self.new.count(end), 1)
        self.assertLess(self.new.index(end), self.new.index(b'command seForDark'))
        self.assertIn(b'case "default"', self.data)


class TheScriptEditorLayoutTest(unittest.TestCase):

    def setUp(self):
        self.data = stack('revscripteditor.rev')

    def contains(self, part, whole):
        # a stack is megabytes: say only what was looked for
        self.assertTrue(part in whole, '%r is not there' % part)

    def test_its_menus_are_as_wide_as_their_titles_off_the_mac(self):
        # nothing sent sizeMenubarButtons, and each title (laid out for the
        # Mac's font) was cut off by the next one on Linux and Windows. It
        # is the first handler of its group's script
        start = self.data.index(b'command sizeMenubarButtons\n')
        text = self.data[start:self.data.index(b'\nend resize', start)]
        self.contains(b'if not (the platform contains "linux" or the platform contains "win") '
                      b'then exit sizeMenubarButtons', text)
        self.contains(b'set the width of button i of me to the formattedWidth of button i of me\n'
                      b'      set the left of button i of me to tLeft\n'
                      b'      put the right of button i of me into tLeft', text)
        # the Script Editor's layout sends resize to its menu bar's group,
        # which sizes them and passes it on as before
        self.contains(b'\ncommand resize\n   sizeMenubarButtons\n   pass resize', text)
        self.contains(b'send "resize" to group "Menubar" of me', self.data)

    def docs_metrics(self):
        start = self.data.index(b'private command metricsInit\n  put "8,20,110,8" into sMetrics["viewFieldMargins"]')
        return self.data[start:self.data.index(b'\nend metricsInit', start)]

    def test_the_docs_panes_buttons_fit_their_words(self):
        text = self.docs_metrics()
        self.contains(b'put 116 into sMetrics["toggleButtonWidth"]', text)
        self.contains(b'put 132 into sMetrics["launchButtonWidth"]', text)
        # the Mac's margin for its resizer, as it was
        self.contains(b'put 0 into sMetrics["toggleButtonMargin"]\n'
                      b'  if seGetPlatform() is "MacOS" then put -30 into sMetrics["toggleButtonMargin"]', text)
        self.assertFalse(b'put 96 into sMetrics["toggleButtonWidth"]' in self.data)

    def test_the_docs_links_are_light_in_a_dark_ide(self):
        # the window's links were the olive it was saved with, unreadable on
        # the dark pane; light, it keeps that olive
        self.contains(b'  get "58,64,43"\n'
                      b'  if the systemAppearance is "dark" then get "150,190,255"\n'
                      b'  set the linkColor of stack revTargetStack(the long id of me) to it', self.docs_metrics())


class TheStartCenterLogoTest(unittest.TestCase):

    def test_a_dark_ide_gets_the_wordmark_with_a_light_b(self):
        text = handler(stack('revCore.livecode'), 'ideCoreFolderPath')
        self.assertIn(b'   put revLicenseType() into tEdition\n'
                      b'   -- OXTB7: the Start Center\'s wordmark with a light "B" while the IDE is dark\n'
                      b'   if pFileName is "logo.png" and the systemAppearance is "dark" then '
                      b'put "logo-dark.png" into pFileName\n', text)

    def test_the_dark_wordmark_is_the_light_one_with_a_lighter_b(self):
        sys.path.insert(0, os.path.join(ROOT, 'tools', 'branding'))
        import ico
        skin = os.path.join(TOOLSET, 'resources', 'community', 'ideSkin')
        for light, dark, least in (('logo.png', 'logo-dark.png', 300),
                                   ('logo@extra-high.png', 'logo-dark@extra-high.png', 1200)):
            with open(os.path.join(skin, light), 'rb') as f:
                w, h, a = ico.png_rgba(f.read())
            with open(os.path.join(skin, dark), 'rb') as f:
                w2, h2, b = ico.png_rgba(f.read())
            self.assertEqual((w, h), (w2, h2), dark)
            lighter = 0
            for y in range(h):
                for x in range(w):
                    pa, pb = a[y][4 * x:4 * x + 4], b[y][4 * x:4 * x + 4]
                    if pa != pb:
                        self.assertGreater(sum(pb[:3]), sum(pa[:3]), '%s at %d,%d' % (dark, x, y))
                        lighter += 1
            self.assertGreater(lighter, least, dark)

    def test_draw_branding_draws_it(self):
        with open(os.path.join(ROOT, 'tools', 'branding', 'draw_branding.py'), encoding='utf-8') as f:
            source = f.read()
        for name in ("'logo-wide-dark.svg'", "'logo-dark.png'", "'logo-dark@extra-high.png'"):
            self.assertIn(name, source)
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tools', 'branding', 'svg', 'logo-wide-dark.svg')))


class TheDictionaryTest(unittest.TestCase):

    def test_its_open_asks_the_library_for_its_dark_look_last(self):
        text = re.sub(rb'\n   --[ ]*$', b'', handler(stack('revdictionary.rev'), 'preOpenStack'))
        self.assertTrue(text.rstrip().endswith(b'   send "initialize" to group "Search"\n'
                                               b'   try\n'
                                               b'      dispatch "oxtbDictionarySetup" to stack "oxtbHelp"\n'
                                               b'   end try'), text[-200:])

    def test_only_a_dark_ide_changes_its_rows(self):
        text = library('oxtbhelp.livecodescript')
        start = text.index('function oxtbDictionaryAlternateRowColour')
        body = text[start:text.index('end oxtbDictionaryAlternateRowColour', start)]
        self.assertIn('if oxtbDictionaryDark() then return kDictionaryDarkAlternate\n   return empty', body)
        start = text.index('function oxtbDictionaryDark')
        dark = text[start:text.index('end oxtbDictionaryDark', start)]
        self.assertIn('put value("oxtbIdeDark()", stack "oxtbToolbar") into tDark', dark)
        self.assertIn('return tDark is true', dark)
        self.assertIn('set the dgProp["alternate row color"] of group "Grid" of card "Index" of stack kDictionary', text)

    def test_only_a_dark_ide_inverts_its_bars(self):
        # its toolbar, footer and list header, light grey gradients
        text = library('oxtbhelp.livecodescript')
        start = text.index('command oxtbDictionaryBars')
        bars = text[start:text.index('end oxtbDictionaryBars', start)]
        for name in ('image "toolbar-backing"', 'image "Footbar"',
                     'graphic "dgBackground" of group "dgHeaderMask" of group "Grid"'):
            self.assertIn(name, bars)
        # not a column's own gradient, which the grid colours
        self.assertNotIn('"Background"', bars)
        self.assertIn('set the ink of tObject to "notSrcCopy"', bars)
        self.assertIn('set the ink of tObject to "srcCopy"', bars)
        setup = text[text.index('command oxtbDictionarySetup'):text.index('end oxtbDictionarySetup')]
        self.assertIn('oxtbDictionaryBars oxtbDictionaryDark()', setup)


class TheResourceCenterWordsTest(unittest.TestCase):

    def test_its_words_are_dark_grey_unless_a_colour_is_set(self):
        text = library('oxtbhelp.livecodescript')
        self.assertIn('constant kRcTextColour = "34,34,34"', text)
        self.assertIn('if the textColor of tStack is empty then set the textColor of tStack to kRcTextColour', text)


class TheCutLabelsTest(unittest.TestCase):
    """Labels of the Standalone Settings and Find and Replace that Linux's
    and Windows' wider fonts cut: made wider as each card opens
    (tests/ide/fit-labels.livecodescript runs them)."""

    def setUp(self):
        self.front = library('revfrontscriptlibrary.livecodescript')

    def body(self, name):
        m = re.search(r'(?ms)^(?:on|command|function) %s\b.*?^end %s\b' % (name, name), self.front)
        self.assertTrue(m, name)
        return m.group(0)

    def test_each_opening_card_asks_first_whatever_else_it_does(self):
        text = self.body('preOpenCard')
        ask = text.index('   try\n      oxtbFitLabelsLater the long id of the target\n   end try\n')
        self.assertLess(ask, text.index('if lNoRecurse then'))
        self.assertEqual(self.front.count('oxtbFitLabelsLater the long id of the target'), 1)

    def test_only_the_three_windows_are_fitted(self):
        # the Standalone Settings, Find and Replace and the Message Box
        self.assertIn('constant kOxtbFitStacks = "revStandaloneSettings,revSearch,Message Box"', self.front)
        for name in ('oxtbFitLabelsLater', 'oxtbFitLabels'):
            text = self.body(name)
            self.assertIn('is not among the items of kOxtbFitStacks then exit %s' % name, text)

    def test_a_label_is_measured_by_what_its_locked_groups_show(self):
        # the Message Box's check boxes were a little wider than their
        # locked groups, which cut their last letters off
        needs = self.body('oxtbFitNeeds')
        self.assertIn('oxtbFitMargin(pControl, 3) - oxtbFitShownWidth(pControl) into tNeeds', needs)
        self.assertIn('(oxtbFitShownWidth(pControl) - the borderWidth of pControl)', needs)
        self.assertNotIn('the width of pControl', needs)
        shown = self.body('oxtbFitShown')
        self.assertIn('if the lockLoc of tOwner then', shown)
        fit = self.body('oxtbFitLabels')
        self.assertIn('put oxtbFitShown(tControl) into tStrip', fit)
        self.assertLess(fit.index('if oxtbFitBlocked(tCard, tControl, tStrip) then next repeat'),
                        fit.index('oxtbFitWidenGroups tControl, tStrip'))

    def test_a_widened_group_keeps_its_controls_where_they_are(self):
        widen = self.body('oxtbFitWidenGroups')
        self.assertIn('put the rect of control i of tOwner & return after tRects', widen)
        self.assertIn('set the rect of control i of tOwner to line i of tRects', widen)
        self.assertLess(widen.index('after tRects'), widen.index('set the rect of tOwner'))
        self.assertLess(widen.index('set the rect of tOwner'), widen.index('to line i of tRects'))

    def test_a_users_card_is_sent_nothing(self):
        text = self.body('oxtbFitLabelsLater')
        stacks = text.index('kOxtbFitStacks then exit oxtbFitLabelsLater')
        self.assertLess(stacks, text.index('send "oxtbFitPendingLabels" to me'))

    def test_only_a_labels_rect_is_set_and_only_on_the_open_card(self):
        text = self.body('oxtbFitLabels')
        sets = re.findall(r'(?m)^\s*set the (\w+) of (\w+)', text)
        self.assertEqual(sets, [('rect', 'tControl')])
        self.assertIn('the long id of this card of tStack is not tCard then exit oxtbFitLabels', text)
        self.assertIn('if tNeeds <= 0 or tNeeds > kOxtbFitMost then next repeat', text)

    def test_a_hidden_control_or_one_in_another_pane_does_not_block(self):
        text = self.body('oxtbFitBlocked')
        self.assertIn('if not oxtbFitSeen(tOther) then next repeat', text)
        self.assertIn('if oxtbFitApart(pControl, tOther) then next repeat', text)

    def test_a_box_of_no_words_on_a_labels_words_is_moved_past_them(self):
        # the Android pane's "In App Purchasin[g]": its check box beside
        # its heading, on the heading's last letters in a wider font
        self.assertIn('oxtbFitUncover tCard, the long id of control i of tCard', self.body('oxtbFitLabels'))
        text = self.body('oxtbFitUncover')
        self.assertIn('the style of pBox is not "checkbox" then exit oxtbFitUncover', text)
        self.assertIn('word 1 to -1 of the label of pBox is not empty then exit oxtbFitUncover', text)
        self.assertIn('if oxtbFitBlocked(pCard, pBox, tStrip, tField) then exit oxtbFitUncover', text)
        sets = re.findall(r'(?m)^\s*set the (\w+) of (\w+)', text)
        self.assertEqual(sets, [('rect', 'pBox')])
        self.assertIn('tOther is pAlso', self.body('oxtbFitBlocked'))

    def test_the_android_push_box_has_a_label(self):
        # field "Push Sender ID" was saved with none: one is made, once,
        # when the pane opens, with no message the IDE would count as an
        # edit of the window
        fit = self.body('oxtbFitLabels')
        self.assertLess(fit.index('oxtbFitPushLabel tCard'), fit.index('repeat with i = 1'))
        text = self.body('oxtbFitPushLabel')
        self.assertIn('if the short name of pCard is not "Android" then exit oxtbFitPushLabel', text)
        self.assertIn('or there is a field "Push Sender ID Label" of pCard then exit oxtbFitPushLabel', text)
        self.assertLess(text.index('lock messages'), text.index('create field "Push Sender ID Label"'))
        self.assertIn('set the text of tLabel to "Push Sender ID"', text)
        data = stack('revstandalonesettings.rev')
        self.assertNotIn(b'Push Sender ID Label', data)
        self.assertIn(b'into field "Push Sender ID"', data)

    def test_the_android_url_scheme_label_is_inside_the_window(self):
        # its field starts 2 pixels before the window: "Custom URL Scheme"
        # lost its "C" there in Linux's font. Its input field's name, and
        # the script that fills it, are as they were
        data = stack('revstandalonesettings.rev')
        self.assertIn(b'\x0c\x00\x11       URL Scheme', data)
        self.assertNotIn(b'\x0c\x00\x11Custom URL Scheme', data)
        self.assertIn(b'into field "Custom URL Scheme"', data)
        self.assertEqual(data.count(b'Custom URL Scheme'), 3)

    def test_the_engine_test_is_there(self):
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', 'fit-labels.livecodescript')))


class TheDarkWordsTest(unittest.TestCase):
    """IDE windows that set their own words black (Replicate, the script
    error window, Change Case), in a dark IDE: the theme's words as each
    opens (tests/ide/dark-words.livecodescript runs the handler)."""

    def setUp(self):
        self.front = library('revfrontscriptlibrary.livecodescript')

    def body(self, name):
        m = re.search(r'(?ms)^(?:on|command|function) %s\b.*?^end %s\b' % (name, name), self.front)
        self.assertTrue(m, name)
        return m.group(0)

    def test_each_opening_stack_asks_whether_the_ide_is_dark(self):
        text = self.body('preOpenStack')
        self.assertIn('   try\n      oxtbDarkStackWords the long id of the target, the systemAppearance is "dark"\n   end try\n', text)
        self.assertLess(text.index('oxtbDarkStackWords'), text.index('pass preOpenStack'))

    def test_only_the_three_windows_of_the_toolset_are_changed_and_only_dark(self):
        self.assertIn('constant kOxtbDarkWordsStacks = "revReplicate,revErrorDisplay,revChangeCase"', self.front)
        text = self.body('oxtbDarkStackWords')
        self.assertIn('if pDark is not true then exit oxtbDarkStackWords', text)
        self.assertIn('is not among the items of kOxtbDarkWordsStacks then exit oxtbDarkStackWords', text)
        self.assertIn('if not (the effective filename of pTarget begins with revEnvironmentToolsetPath() & slash) then exit', text)
        self.assertIn('if the backgroundColor of pTarget is not empty then exit oxtbDarkStackWords', text)
        # black only, emptied: the theme's
        self.assertIn('if tColour is "black" or tColour is "0,0,0" or tColour is "#000000" then\n'
                      '      set the foregroundColor of pTarget to empty', text)
        self.assertNotIn('save stack', text)


class TheDarkMessageFieldsTest(unittest.TestCase):
    """The Message Box's Multiple Lines card fills its two fields white; in
    a dark IDE they take the theme's field colours as the box opens
    (tests/ide/dark-words.livecodescript runs the handler)."""

    def setUp(self):
        self.front = library('revfrontscriptlibrary.livecodescript')

    def body(self, name):
        m = re.search(r'(?ms)^(?:on|command|function) %s\b.*?^end %s\b' % (name, name), self.front)
        self.assertTrue(m, name)
        return m.group(0)

    def test_each_opening_stack_asks_whether_the_ide_is_dark(self):
        text = self.body('preOpenStack')
        self.assertIn('   try\n      oxtbDarkMessageFields the long id of the target, the systemAppearance is "dark"\n   end try\n', text)
        self.assertLess(text.index('oxtbDarkMessageFields'), text.index('pass preOpenStack'))

    def test_its_constant_comes_before_its_handler(self):
        self.assertIn('constant kOxtbMessageFields = "Message Field,Results"', self.front)
        self.assertLess(self.front.index('constant kOxtbMessageFields'),
                        self.front.index('command oxtbDarkMessageFields'))

    def test_only_the_toolset_message_box_and_only_dark(self):
        text = self.body('oxtbDarkMessageFields')
        self.assertIn('if pDark is not true then exit oxtbDarkMessageFields', text)
        self.assertIn('if the short name of pTarget is not "Message Box" then exit oxtbDarkMessageFields', text)
        self.assertIn('if not (the effective filename of pTarget begins with revEnvironmentToolsetPath() & slash) then exit oxtbDarkMessageFields', text)
        self.assertIn('if there is not a card "Multiple Lines" of pTarget then exit oxtbDarkMessageFields', text)
        # white only, emptied: the theme's; never saved
        self.assertIn('if tColour is "255,255,255" or tColour is "white" or tColour is "#FFFFFF" then\n'
                      '         set the backgroundColor of tField to empty', text)
        self.assertNotIn('opaque', text)
        self.assertNotIn('save stack', text)

    def test_the_two_fields_are_the_stacks_own(self):
        box = stack('revmessagebox.rev')
        for name in (b'Message Field', b'Results'):
            self.assertIn(name, box)
        self.assertIn(b'Multiple Lines', box)


class TheDarkErrorGridTest(unittest.TestCase):
    """The script error window's list draws the line between its columns
    in its borderColor, saved light grey; in a dark IDE it is a dark grey
    as the window opens (tests/ide/dark-words.livecodescript runs the
    handler, and the screenshot tour pictures the window)."""

    def setUp(self):
        self.front = library('revfrontscriptlibrary.livecodescript')

    def body(self, name):
        m = re.search(r'(?ms)^(?:on|command|function) %s\b.*?^end %s\b' % (name, name), self.front)
        self.assertTrue(m, name)
        return m.group(0)

    def test_each_opening_stack_asks_whether_the_ide_is_dark(self):
        text = self.body('preOpenStack')
        self.assertIn('   try\n      oxtbDarkErrorGrid the long id of the target, the systemAppearance is "dark"\n   end try\n', text)
        self.assertLess(text.index('oxtbDarkErrorGrid'), text.index('pass preOpenStack'))

    def test_its_constants_come_before_its_handler(self):
        self.assertIn('constant kOxtbErrorGrid = "220,220,220"', self.front)
        self.assertIn('constant kOxtbDarkErrorGrid = "64,64,64"', self.front)
        handler_at = self.front.index('command oxtbDarkErrorGrid')
        self.assertLess(self.front.index('constant kOxtbErrorGrid'), handler_at)
        self.assertLess(self.front.index('constant kOxtbDarkErrorGrid'), handler_at)

    def test_only_the_toolset_error_window_and_only_dark(self):
        text = self.body('oxtbDarkErrorGrid')
        self.assertIn('if pDark is not true then exit oxtbDarkErrorGrid', text)
        self.assertIn('if the short name of pTarget is not "revErrorDisplay" then exit oxtbDarkErrorGrid', text)
        self.assertIn('if not (the effective filename of pTarget begins with revEnvironmentToolsetPath() & slash) '
                      'then exit oxtbDarkErrorGrid', text)
        # the saved grey only; never saved
        self.assertIn('if the borderColor of tField is kOxtbErrorGrid then\n'
                      '      set the borderColor of tField to kOxtbDarkErrorGrid', text)
        self.assertNotIn('save stack', text)

    def test_the_field_is_the_stacks_own(self):
        window = stack('reverrordisplay.rev')
        self.assertIn(b'Error', window)
        self.assertIn(b'revErrorDisplay', window)


class TheDarkIconsTest(unittest.TestCase):
    """The Inspector's three dark icons (the table grid, Center, the
    Geometry pane's arrows) in a dark IDE: a light copy with the same id in
    each inspector, which its buttons find first; gone when it is light
    (tests/ide/dark-icons.livecodescript runs the handler, and the
    screenshot tour's ICON check pictures the panes)."""

    def setUp(self):
        self.front = library('revfrontscriptlibrary.livecodescript')

    def body(self, name):
        m = re.search(r'(?ms)^(?:on|command|function) %s\b.*?^end %s\b' % (name, name), self.front)
        self.assertTrue(m, name)
        return m.group(0)

    def test_each_opening_stack_asks_whether_the_ide_is_dark(self):
        text = self.body('preOpenStack')
        self.assertIn('   try\n      oxtbInspectorDarkIcons the long id of the target, the systemAppearance is "dark"\n'
                      '   end try\n', text)
        self.assertLess(text.index('oxtbInspectorDarkIcons'), text.index('pass preOpenStack'))

    def test_only_the_inspectors_three_icons(self):
        self.assertIn('constant kOxtbDarkIcons = "202672,200451,200888"', self.front)
        text = self.body('oxtbInspectorDarkIcons')
        self.assertIn('if not (tStack is "revTemplatePalette" or tStack begins with "revPropertyPalette") '
                      'then exit oxtbInspectorDarkIcons', text)
        # whatever happens, the caller's messages and defaultStack come back
        self.assertIn('   try\n      oxtbDarkIconsMake tStack, pDark\n   catch tError\n   end try\n'
                      '   set the defaultStack to tDefault\n   set the lockMessages to tLocked\n', text)

    def test_a_copy_has_the_icons_id_and_revicons_is_not_changed(self):
        text = self.body('oxtbDarkIconsMake')
        self.assertIn('put the long id of image id tIcon of stack "revIcons" into tOriginal', text)
        self.assertIn('create invisible image ("oxtbDarkIcon" && tIcon) in tGroup', text)
        # its light picture is made once, and each window's copy has it
        self.assertIn('if sOxtbLightIcons[tIcon] is empty then '
                      'put oxtbLightIcon(the imageData of tOriginal) into sOxtbLightIcons[tIcon]\n'
                      '         set the imageData of tCopy to sOxtbLightIcons[tIcon]\n', text)
        self.assertIn('set the alphaData of tCopy to the alphaData of tOriginal', text)
        self.assertIn('set the id of tCopy to tIcon', text)
        # only the copies are set or deleted: no button's icon is another
        self.assertNotRegex(text, r'set the (?:icon|hilitedIcon|armedIcon|visitedIcon) of tButton to (?!0\b|it\b)')
        self.assertNotIn('of stack "revIcons" to', text)
        for word in ('save stack', 'set the cOxtb'):
            self.assertNotIn(word, text)

    def test_a_copy_is_found_only_in_its_group(self):
        text = self.body('oxtbDarkIconCopy')
        self.assertIn('if the short name of the owner of tImage is not "oxtbDarkIcons" then return empty', text)

    def test_the_light_picture_keeps_hue_and_saturation(self):
        text = self.body('oxtbLightIcon')
        self.assertIn('if tMost + tLeast < 255 then\n         put 255 - tMost - tLeast into tMore', text)
        self.assertIn('put byte i of pData & numToByte(tRed) & numToByte(tGreen) & numToByte(tBlue) after tOut', text)

    def test_the_engine_test_is_there(self):
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', 'dark-icons.livecodescript')))


class TheEditorsDarkIconsTest(unittest.TestCase):
    """The Script Editor's dark blue arrows (Undo, Redo, Step Into, Step
    Over, Step Out) in a dark IDE: light copies, as the Inspector's icons
    have (tests/ide/editor-dark-icons.livecodescript runs the handler, and
    the screenshot tour's ICON check pictures the window)."""

    def setUp(self):
        self.front = library('revfrontscriptlibrary.livecodescript')

    def test_only_the_editors_five_icons(self):
        self.assertIn('constant kOxtbEditorIcons = "205006,205007,205002,205001,205000"', self.front)
        text = re.search(r'(?ms)^command oxtbEditorDarkIcons\b.*?^end oxtbEditorDarkIcons\b', self.front).group(0)
        # whatever happens, the caller's messages and defaultStack come back
        self.assertIn('   try\n      oxtbDarkIconsMake the short name of pEditor, pDark, kOxtbEditorIcons\n   catch tError\n   end try\n'
                      '   set the defaultStack to tDefault\n   set the lockMessages to tLocked\n', text)

    def test_each_new_editor_has_them_before_it_shows(self):
        back = library('revbackscriptlibrary.livecodescript')
        text = re.search(r'(?ms)^command revEditScriptInNewWindow\b.*?^end revEditScriptInNewWindow\b', back).group(0)
        # a fault of theirs does not keep the window from opening
        made = ('   try\n      dispatch "oxtbEditorDarkIcons" to stack "revFrontScriptLibrary" '
                'with tEditor, the systemAppearance is "dark"\n   end try\n')
        self.assertIn(made, text)
        self.assertLess(text.index('clone invisible stack'), text.index(made))
        self.assertLess(text.index(made), text.index('send "revGoScriptEditor tEditor" to me'))

    def test_the_engine_test_is_there(self):
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', 'editor-dark-icons.livecodescript')))


class TheMessageWatcherTest(unittest.TestCase):
    """The watcher hides the IDE's messages by asking revOKTarget, which
    knew only stacks named rev...: the Tools palette's timer in
    oxtbtoolbar filled it (tests/ide/message-watcher.livecodescript runs
    it)."""

    def setUp(self):
        front = library('revfrontscriptlibrary.livecodescript')
        m = re.search(r'(?ms)^function revOKTarget\b.*?^end revOKTarget\b', front)
        self.ok = m.group(0)
        m = re.search(r'(?ms)^private function revOKTargetInToolset\b.*?^end revOKTargetInToolset\b', front)
        self.toolset = m.group(0) if m else ''

    def test_the_ides_oxt_stacks_are_the_ides_only_in_the_toolset(self):
        self.assertIn('if char 1 to 3 of tStackName is "oxt" and revOKTargetInToolset(tStack) then return true',
                      self.ok)
        self.assertIn('put the effective filename of me into tToolset', self.toolset)
        self.assertIn('delete item -2 to -1 of tToolset', self.toolset)

    def test_what_it_answered_before_it_still_answers(self):
        lines = [l.strip() for l in self.ok.split('\n')]
        rev = lines.index('if char 1 to 3 of tStackName is "rev" then return true')
        oxt = next(i for i, l in enumerate(lines) if l.startswith('if char 1 to 3 of tStackName is "oxt"'))
        self.assertLess(rev, oxt)
        self.assertEqual(lines[-2:], ['return false', 'end revOKTarget'])

    def test_the_ides_oxt_stacks_are_in_the_toolset(self):
        for path in (('libraries', 'oxtbtoolbar.livecodescript'), ('libraries', 'oxtbhelp.livecodescript'),
                     ('updates', 'oxtUpdater.livecodescript')):
            self.assertTrue(os.path.isfile(os.path.join(TOOLSET, *path)), path)

    def test_the_engine_test_is_there(self):
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', 'message-watcher.livecodescript')))

    def test_the_message_type_field_starts_after_its_labels_words(self):
        # it started 10 pixels inside "Message Type:", where Linux's fonts
        # draw the colon; it starts after the words, or there when they
        # are narrower, and ends 8 pixels from the window's edge as before
        text = handler(stack('revmessagewatcher.rev'), 'resizeStack')
        self.assertIn(b'get max(the formattedWidth of fld "Type Label" - 4, '
                      b'the right of fld "Type Label" - 10)', text)
        self.assertIn(b'set the rect of fld "Message Type" to it, the top of fld "Type Label", '
                      b'the width of me - 8, the top of fld "Type Label" + 23', text)
        self.assertNotIn(b'set the left of field "Message Type"', text)
        self.assertNotIn(b'set the width of field "Message Type"', text)
        # the rest of the window is laid out as before
        for line in (b'set the width of field "Object Name" to the width of this card - the left of field '
                     b'"Object Name" - 8',
                     b'set the right of fld "object name" to the right of this cd - 8',
                     b'set the top of fld "Type Label" to the bottom of fld "Messages" + 40',
                     b'# OK-2008-03-14 : Bug 6064'):
            self.assertIn(line, text)


class ThePreferencesTest2(unittest.TestCase):
    """Reset All Preferences to Defaults, which stopped on an error after
    it made the new preferences; the colour menus' labels; the Updates
    pane; the Compatibility pane's legacy drivers, never downloaded
    (tests/ide/preferences.livecodescript runs them, and the tour's
    preferences-reset step clicks Reset in the whole IDE)."""

    def setUp(self):
        self.data = stack('revpreferencesgui.rev')

    def test_reset_calls_nothing_this_ide_has_not(self):
        for gone in (b'\n   idePropertyInspectorXMLDeleteUserOrdering\n',
                     b'\n  revIDEMessageSend "idePreferenceChanged:cShowRevolutionStacks"\n',
                     b'\n  ideCorePropertyInspectorRefreshPropertyLabels\n',
                     b'button "Never notify me of releases"',
                     b'put 2 into field "gridSize" of card "general" of me'):
            self.assertFalse(gone in self.data, gone)
        self.assertEqual(self.data.count(b'put 2 into fld "gridSize" of cd "Appearance" of me'), 1)
        self.assertEqual(self.data.count(b'  dispatch "ideShowUIElements"\n'), 1)
        self.assertEqual(self.data.count(b'   if there is a stack "idePropertyInspector" then\n'
                                         b'      send "idePropertyInspectorCacheDelete" to stack "idePropertyInspector"\n'
                                         b'   end if\n'), 1)

    def test_the_colour_menus_show_the_colours_name(self):
        self.assertEqual(self.data.count(b'   set the label of me to colorToName(pColor)\n'), 2)
        self.assertFalse(b'set the label of me to pColor' in self.data)
        self.assertFalse(b'set the label of me to  pColor' in self.data)

    def test_the_updates_pane_hides_what_only_livecodes_installer_read(self):
        with open(os.path.join(ROOT, 'tools', 'branding', 'scripts', 'prefs-updates-open.new.txt'), 'rb') as f:
            text = f.read().replace(b'\r\n', b'\n')
        self.assertIn(b'repeat for each item tKind in "stable,maintainence,beta,development"\n'
                      b'      hide button ("Notify me of" && tKind && "releases") of cd "Updates"\n', text)
        # (padded() puts its spaces above the handler's last line)
        head = text.rsplit(b'\n', 1)[0]
        self.assertTrue(head in self.data)

    def test_legacy_drivers_are_never_downloaded(self):
        # Download Now fetched a stack from OXT Lite 7's address and ran it
        self.assertFalse(b'openxtalk.net' in self.data)
        self.assertFalse(b'LegacyDriverInstaller.rev"' in self.data)
        self.assertTrue(b'  return empty -- OXTB7: none to download' in self.data)
        with open(os.path.join(ROOT, 'tools', 'branding', 'scripts', 'prefs-legacy-drivers.new.txt'), 'rb') as f:
            text = f.read().replace(b'\r\n', b'\n').decode('ascii')
        # hidden first, on every platform; never shown again
        self.assertLess(text.index('  set the visible of button "Download Now" of me to false\n'),
                        text.index('  if the platform is "linux" then\n'))
        self.assertEqual(text.count('"Download Now" of me to true'), 0)
        # drivers already installed are offered as before
        self.assertIn('    if legacyDriversPresent() then\n'
                      '      set the visible of button "Use Legacy Drivers" of me to true\n', text)
        self.assertIn('set the text of field "Label" of me to the cLegacyDriversNotPresentText of me', text)
        # the words, the field's and the property's it puts back
        self.assertEqual(self.data.count(b'The older ones, from version 2.8.1, are not offered for download'), 2)
        self.assertFalse(b'Click the download button' in self.data)
        # shown on Linux too, where the screenshot tour's BRAND check reads
        # it: no other product's name
        self.assertEqual(self.data.count(b'changed in version 2.9.'), 2)
        self.assertEqual(self.data.count(b'they only work in old 32-bit versions.'), 2)
        self.assertFalse(b'32-bit Revolution' in self.data)
        self.assertFalse(b'changed in Revolution 2.9' in self.data)

    def test_check_for_updates_runs_oxtb7s_updater_first(self):
        ide = library('revidelibrary.livecodescript')
        m = re.search(r'(?ms)^command revIDECheckForUpdates\b.*?^end revIDECheckForUpdates\b', ide)
        text = m.group(0)
        ours = text.index('send "oxtRunUpdateCheck" to stack "oxtUpdater"')
        self.assertLess(ours, text.index('open process tCommand for neither'))
        self.assertIn('if there is a stack "oxtUpdater" then', text)

    def test_the_tour_clicks_reset_last(self):
        with open(os.path.join(ROOT, 'tools', 'ci', 'ui-tour.livecodescript'), encoding='utf-8') as f:
            tour = f.read()
        steps = re.search(r'constant kSteps = "([^"]*)"', tour).group(1).split(',')
        self.assertEqual(steps[-1], 'preferences-reset')
        self.assertIn('send "mouseUp" to button "Reset Preferences to Defaults"', tour)

    def test_the_engine_test_is_there(self):
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', 'preferences.livecodescript')))


class TheIdesHandlersTest(unittest.TestCase):
    """A call to an IDE handler (ideSomething, revIDESomething) that no IDE
    file has is an error when it runs: Reset All Preferences to Defaults stopped on
    three of LiveCode 8's. Every such call left is one no one reaches,
    named here with why."""

    UNREACHED = {
        # the Project Browser's custom controls and localisation, LiveCode
        # 8's, which nothing in this IDE turns on or calls
        'idecustomcontrolclone', 'idecustomcontrolcreateonstack', 'idelanguagesettext',
        # LiveCode 8's Project Browser (ideProjectBrowser.livecode), which
        # this IDE does not open, and a stack name in its saved properties
        'idelog', 'idecursors',
    }

    def test_every_ide_handler_called_is_one_the_ide_has(self):
        texts = {}
        for folder, _, names in os.walk(TOOLSET):
            for name in names:
                if name.endswith(('.rev', '.livecode', '.livecodescript', '.oxtstack')):
                    path = os.path.join(folder, name)
                    with open(path, 'rb') as f:
                        texts[path] = f.read().decode('latin-1').replace('\r\n', '\n').replace('\r', '\n')
        defined = set()
        for text in texts.values():
            for m in re.finditer(r'(?im)^[ \t]*(?:private[ \t]+)?(?:on|command|function|getprop|setprop)[ \t]+(\w+)', text):
                defined.add(m.group(1).lower())
        missing = {}
        for path, text in texts.items():
            for line in text.split('\n'):
                s = line.strip()
                if not s or s.startswith(('--', '#', '//')):
                    continue
                names = [m.group(1) for m in re.finditer(r'\b((?:ide|revIDE)[A-Z]\w*)\(', s)]
                m = re.match(r'(?:(?:then|else)\s+)?((?:ide|revIDE)[A-Z]\w*)\b(?!\s*[(=])', s)
                if m:
                    names.append(m.group(1))
                for n in names:
                    if n.lower() not in defined and n.lower() not in self.UNREACHED:
                        missing.setdefault(n, set()).add(os.path.relpath(path, TOOLSET))
        self.assertEqual(missing, {})


class TheToolsSmallMenusTest(unittest.TestCase):
    """The small menus under the shapes and the paint tools (fill colour,
    line colour, line size...) were 70 to 140 pixels wide in places 19
    wide, so each picture was drawn away from its place and its button
    covered the ones right of it (tests/ide/tools-palette.livecodescript
    opens the palette and checks their places)."""

    def setUp(self):
        self.text = library('oxtbtoolbar.livecodescript')

    def test_the_palettes_setup_makes_them_one_place_wide(self):
        setup = self.text[self.text.index('command oxtbToolsSetup'):self.text.index('end oxtbToolsSetup')]
        self.assertIn('oxtbToolsSmallMenus', setup)
        # in every look: before the look's own layout, in a try of its own
        self.assertLess(setup.index('oxtbToolsSmallMenus'), setup.index('if oxtbModern() then'))

    def test_only_menus_with_a_picture_wider_than_a_place_change(self):
        body = self.text[self.text.index('command oxtbToolsSmallMenus'):self.text.index('end oxtbToolsSmallMenus')]
        self.assertIn('if the style of tButton is not "menu" or the icon of tButton is 0 then next repeat', body)
        self.assertIn('if the width of tButton <= kToolsSlot then next repeat', body)
        self.assertIn('set the left of tButton to tLeft', body)
        self.assertRegex(self.text, r'constant kToolsSlot = 19\n')

    def test_its_constants_come_before_it(self):
        at = self.text.index('command oxtbToolsSmallMenus')
        for name in ('kToolsPaint', 'kToolsSlot', 'kToolsStack'):
            self.assertLess(self.text.index('constant %s ' % name), at, name)

    def test_the_stack_file_is_unchanged(self):
        # the menus keep their widths in revtools.rev: only the palette in
        # memory changes, so the classic stack opens anywhere as it was
        data = stack('revtools.rev')
        self.assertIn(b'Fill color', data)
        self.assertNotIn(b'oxtbToolsSmallMenus', data)


class ThePluginsTest(unittest.TestCase):
    """The plugins OXTB7 ships (Development > Plugins), which the tour's
    plugins step pictures: the sample plugin names OXTB7, and its Help
    card points to the OpenXTalk forums"""

    def setUp(self):
        with open(os.path.join(ROOT, 'ide', 'Tools', 'Plugins', 'revexample.rev'), 'rb') as f:
            self.example = f.read()

    def test_the_sample_plugin_names_oxtb7(self):
        for gone in (b'Revolution plugins', b'control Revolution sends', b'the Revolution plugins',
                     b'use-revolution@lists.runrev.com', b'Transcript message', b'Contine work'):
            self.assertNotIn(gone, self.example, gone)
        self.assertIn(b'that OXTB7 plugins receive.', self.example)
        self.assertIn(b'a new control OXTB7 sends "revSelectedObjectChanged" to the plugin.', self.example)
        self.assertIn(b'ask at https://www.openxtalk.org/forum/', self.example)
        self.assertIn(b'xTalk message     \x00', self.example)
        # the forum the Help menu opens
        self.assertIn('constant kForums = "https://www.openxtalk.org/forum/"', library('oxtbhelp.livecodescript'))

    def test_the_tour_pictures_every_plugin_it_ships(self):
        with open(os.path.join(ROOT, 'tools', 'ci', 'ui-tour.livecodescript'), encoding='utf-8') as f:
            tour = f.read()
        names = re.search(r'constant kPlugins = "([^"]*)"', tour).group(1).split(',')
        shipped = sorted(n for n in os.listdir(os.path.join(ROOT, 'ide', 'Tools', 'Plugins')) if n.endswith('.rev'))
        # each named by its stack's name, which its file holds
        stacks = []
        for name in shipped:
            with open(os.path.join(ROOT, 'ide', 'Tools', 'Plugins', name), 'rb') as f:
                stacks.append(f.read())
        for plugin in names:
            # (a name is kept after its length, its last byte a 0)
            self.assertTrue(any(bytes([len(plugin) + 1]) + plugin.encode() + b'\x00' in data for data in stacks),
                            plugin)
        self.assertEqual(len(names), len(shipped))
        step = tour[tour.index('\non tour_plugins'):tour.index('\nend tour_plugins')]
        self.assertIn('send "menuPick" && quote & "Plugins|" & tName & quote to button "Development"', step)

    def test_no_plugin_downloads_a_stack_to_open(self):
        # GoRevNet fetched a stack from fourthworld.net over plain http and
        # opened it as it opened; OXTB7 does not ship it
        plugins = os.path.join(ROOT, 'ide', 'Tools', 'Plugins')
        self.assertNotIn('Go_RevNet.rev', os.listdir(plugins))
        for name in os.listdir(plugins):
            with open(os.path.join(plugins, name), 'rb') as f:
                data = f.read()
            self.assertNotIn(b'fourthworld.net/revnet', data, name)
            self.assertNotIn(b'decompress( url', data, name)
        with open(os.path.join(ROOT, 'Installer', 'package.txt'), encoding='utf-8') as f:
            self.assertNotIn('Go_RevNet', f.read())


class TheTourTest(unittest.TestCase):

    def test_preferences_change_pane_as_a_click_does(self):
        with open(os.path.join(ROOT, 'tools', 'ci', 'ui-tour.livecodescript'), encoding='utf-8') as f:
            tour = f.read()
        self.assertIn('send "sectionChange" to field "Menu" of this card of stack "revPreferencesGUI"', tour)
        # the field's own handler, which the tour's send reaches
        self.assertIn(b'on selectionChanged', stack('revpreferencesgui.rev'))


class TheRulersTest(unittest.TestCase):
    """View > Rulers: on Linux the horizontal ruler's window came up 32
    pixels tall, its stack's minHeight, and each resizeStack of the ruler
    fitted the rulers again, which froze the IDE. tests/ide/rulers.livecodescript
    runs the rulers; this keeps the two halves of the fix and the tour's
    pictures of them"""

    def test_a_rulers_own_resize_does_not_fit_the_rulers_again(self):
        rulers = library('revrulersscriptlibrary.livecodescript')
        handler = rulers[rulers.index('\non resizeStack'):rulers.index('\nend resizeStack')]
        guard = 'if char 1 to 9 of revTargetStack() is "revRulers" then pass resizeStack'
        self.assertIn(guard, handler)
        self.assertLess(handler.index(guard), handler.index('revPartCalculateRulers'))

    def test_the_ruler_may_be_as_short_as_it_is(self):
        back = library('revbackscriptlibrary.livecodescript')
        handler = back[back.index('\non revCalculateRulers'):back.index('\nend revCalculateRulers')]
        self.assertIn('set the minHeight of stack "revRulersH" to 14', handler)
        # before the ruler is shown at its height
        self.assertLess(handler.index('minHeight'), handler.index('show stack "revRulersH"'))

    def test_the_tour_pictures_the_rulers_and_the_icon_chooser(self):
        with open(os.path.join(ROOT, 'tools', 'ci', 'ui-tour.livecodescript'), encoding='utf-8') as f:
            tour = f.read()
        steps = re.search(r'constant kSteps = "([^"]*)"', tour).group(1).split(',')
        self.assertIn('icon-chooser', steps)
        self.assertIn('rulers', steps)
        step = tour[tour.index('\non tour_rulers'):tour.index('\nend tour_rulers')]
        self.assertIn('tourShot "revRulersH", "rulers-horizontal"', step)
        self.assertIn('tourShot "revRulersV", "rulers-vertical"', step)
        # the rulers are closed again, as View > Rulers closes them
        self.assertEqual(step.count('send "menuPick" && quote & "Rulers" & quote to button "View"'), 2)
        step = tour[tour.index('\non tour_icon_chooser'):tour.index('\nend tour_icon_chooser')]
        self.assertIn('"revIconChooser"', step)


if __name__ == '__main__':
    unittest.main()
