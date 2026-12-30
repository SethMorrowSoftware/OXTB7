"""tools/ci/ui_tour.py, the pictures of the IDE's windows: how it reads the
tour's lines, what it calls a finding, how it compares them with
tools/ci/ui-tour-baseline.txt and the page it writes; and that the tour
script, the baseline and the workflows that run it agree with each other.
The tour itself runs in the real IDE, in CI (build-linux.yml,
build-windows.yml).

    python3 -m unittest discover -s tests/tools"""

import os
import re
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))
import ui_tour  # noqa: E402

TOUR = os.path.join(ROOT, 'tools', 'ci', 'ui-tour.livecodescript')
WORKFLOWS = os.path.join(ROOT, '.github', 'workflows')

LOG = (
    'STARTED\n'
    'INFO the IDE has started\n'
    'SHOT 01-toolbar.png\trevMenubar\tOXTB7\n'
    'BRAND toolbar\tbutton "Help" (10)\tLiveCode\tLiveCode 7.1.4 Release Notes\n'
    'STEP toolbar ok\n'
    'SHOT 02-about.png\trevAbout\tAbout OXTB7\n'
    'FIT about\tfield "Credits" (3)\t12 lines in 9\n'
    'FIT about\tfield "Credits" (3)\t12 lines in 9\n'
    'READ about\tfield "Menu" (2)\tits selected line\'s words are 41 from its hilite\n'
    'ICON about\tbutton "Grid" (4)\tits picture (icon 202672, at 1,2,3,4) is 27 from what it is drawn on\n'
    'INK about\tfield "Words" (5)\tits words are 0 from what they are drawn on\n'
    'ERROR can\'t find handler | 573\n'
    'STEP about FAILED 219,12,4\n'
    'DONE\n')


def text(path):
    """A file's text as the repository holds it, whatever a Windows
    checkout did to its line ends"""
    with open(path, 'rb') as f:
        return f.read().replace(b'\r\n', b'\n').decode('utf-8')


def tour_constant(name):
    m = re.search(r'^constant %s = "([^"]*)"' % name, text(TOUR), re.M)
    return m.group(1)


class ParseLogTest(unittest.TestCase):

    def test_reads_every_kind_of_line(self):
        run = ui_tour.parse_log(LOG)
        self.assertTrue(run['started'])
        self.assertTrue(run['done'])
        self.assertEqual(run['steps'], [('toolbar', True, ''), ('about', False, '219,12,4')])
        self.assertEqual(run['errors'], ["can't find handler | 573"])
        self.assertEqual(run['shots'], [('01-toolbar.png', 'revMenubar', 'OXTB7'),
                                        ('02-about.png', 'revAbout', 'About OXTB7')])
        self.assertEqual(run['brand'], [('toolbar', 'button "Help" (10)', 'LiveCode',
                                         'LiveCode 7.1.4 Release Notes')])
        self.assertEqual(run['fit'], [('about', 'field "Credits" (3)', '12 lines in 9')] * 2)
        self.assertEqual(run['read'], [('about', 'field "Menu" (2)', "its selected line's words are 41 from its hilite")])
        self.assertEqual(run['icon'], [('about', 'button "Grid" (4)',
                                        'its picture (icon 202672, at 1,2,3,4) is 27 from what it is drawn on')])
        self.assertEqual(run['ink'], [('about', 'field "Words" (5)', 'its words are 0 from what they are drawn on')])
        self.assertEqual(run['info'], ['the IDE has started'])

    def test_a_run_cut_short_says_how_and_where(self):
        run = ui_tour.parse_log('STARTED\nSTEP toolbar ok\n')
        run['shots'] = [('03-plugins-revexample.png', 'revExample', 'Example')]
        run['ended'] = 'the IDE was still running after 600 s'
        run['where'] = ['812 MCS_read  (in oxtb7)']
        self.assertEqual(ui_tour.problems(run, 'light'),
                         ['light: the tour did not get to its end (last step: toolbar, last picture: '
                          'plugins-revexample; the IDE was still running after 600 s)',
                          'light:   | 812 MCS_read  (in oxtb7)'])

    def test_a_windows_log_reads_the_same(self):
        self.assertEqual(ui_tour.parse_log(LOG.replace('\n', '\r\n')), ui_tour.parse_log(LOG))

    def test_a_log_cut_short_is_not_done(self):
        run = ui_tour.parse_log('STARTED\nSTEP toolbar ok\n')
        self.assertTrue(run['started'])
        self.assertFalse(run['done'])
        self.assertEqual(ui_tour.problems(run, 'dark'),
                         ['dark: the tour did not get to its end (last step: toolbar)'])
        self.assertEqual(ui_tour.problems(ui_tour.parse_log(''), 'light'),
                         ['light: the tour never started'])

    def test_a_failed_step_and_a_script_error_are_problems(self):
        run = ui_tour.parse_log(LOG)
        self.assertEqual(ui_tour.problems(run, 'light'),
                         ['light: step about failed: 219,12,4',
                          "light: script error in the IDE: can't find handler | 573"])


class FindingsTest(unittest.TestCase):

    def run_of(self):
        return ui_tour.parse_log(LOG)

    def test_a_brand_finding_is_of_every_platform_and_a_fit_of_one(self):
        found = ui_tour.findings(self.run_of(), 'linux')
        self.assertEqual(found, ['BRAND\ttoolbar\tbutton "Help" (10)\tLiveCode',
                                 'FIT\tlinux\tabout\tfield "Credits" (3)',
                                 'READ\tlinux\tabout\tfield "Menu" (2)',
                                 'ICON\tlinux\tabout\tbutton "Grid" (4)',
                                 'INK\tlinux\tabout\tfield "Words" (5)'])
        self.assertEqual(ui_tour.findings(self.run_of(), 'win32')[1],
                         'FIT\twindows\tabout\tfield "Credits" (3)')
        self.assertEqual(ui_tour.findings(self.run_of(), 'darwin')[1],
                         'FIT\tmacos\tabout\tfield "Credits" (3)')

    def test_platform_names(self):
        self.assertEqual(ui_tour.platform_name('linux'), 'linux')
        self.assertEqual(ui_tour.platform_name('freebsd14'), 'freebsd')
        self.assertEqual(ui_tour.platform_name('win32'), 'windows')
        self.assertEqual(ui_tour.platform_name('darwin'), 'macos')

    def test_compare_new_and_gone(self):
        found = ['BRAND\ta\tb\tLiveCode', 'FIT\tlinux\tx\ty']
        allowed = ['BRAND\ta\tb\tLiveCode', 'BRAND\tgone\tb\tRevolution',
                   'FIT\tlinux\told\tz', 'FIT\twindows\tx\ty']
        new, gone = ui_tour.compare(found, allowed, 'linux')
        self.assertEqual(new, ['FIT\tlinux\tx\ty'])
        # another platform's FIT is not looked for here, so never "gone"
        self.assertEqual(gone, ['BRAND\tgone\tb\tRevolution', 'FIT\tlinux\told\tz'])

    def test_a_read_finding_is_of_one_platform_as_a_fit_is(self):
        # how a selected line is drawn is the platform's theme's
        found = ['READ\tlinux\tpreferences-general\tfield "Menu" (2)']
        allowed = ['READ\twindows\tpreferences-general\tfield "Menu" (2)',
                   'READ\tlinux\tapplication-browser\tfield "List" (4)']
        new, gone = ui_tour.compare(found, allowed, 'linux')
        self.assertEqual(new, found)
        self.assertEqual(gone, ['READ\tlinux\tapplication-browser\tfield "List" (4)'])

    def test_an_icon_finding_is_of_one_platform_as_a_fit_is(self):
        # what a window's icons are drawn on is the platform's theme's
        found = ['ICON\tlinux\tinspector-contents\tbutton "New key" (14)']
        allowed = ['ICON\twindows\tinspector-contents\tbutton "New key" (14)',
                   'ICON\tlinux\tinspector-geometry\tbutton "Top object" (8)']
        new, gone = ui_tour.compare(found, allowed, 'linux')
        self.assertEqual(new, found)
        self.assertEqual(gone, ['ICON\tlinux\tinspector-geometry\tbutton "Top object" (8)'])

    def test_the_page_notes_an_icon_finding(self):
        with tempfile.TemporaryDirectory() as work:
            ui_tour.write_page(work, {'dark': ui_tour.parse_log(LOG)}, 'Shots')
            page = text(os.path.join(work, 'index.html'))
        self.assertIn('dark: button &quot;Grid&quot; (4): its picture (icon 202672', page)

    def test_nothing_new_and_nothing_gone_against_itself(self):
        found = ui_tour.findings(self.run_of(), 'linux')
        self.assertEqual(ui_tour.compare(found, found, 'linux'), ([], []))


class PicturesTest(unittest.TestCase):
    """--log-pictures: a window with a finding not in the baseline, in the
    log, where the log is all that can be read"""

    def test_the_pictures_are_of_the_new_findings_windows_once_each(self):
        run = ui_tour.parse_log(LOG)
        found = ui_tour.findings(run)
        fits = [f for f in found if not f.startswith('BRAND')]
        out = tempfile.mkdtemp()
        try:
            for appearance in ('light', 'dark'):
                os.makedirs(os.path.join(out, appearance, 'shots'))
            for name in ('07-about.png', '08-about-legal.png'):
                with open(os.path.join(out, 'light', 'shots', name), 'wb') as f:
                    f.write(b'\x89PNG light')
            # no dark picture of it: only what was pictured is printed
            pictures = ui_tour.pictures_of(found, {'light': run, 'dark': run}, out)
            self.assertEqual(pictures, [('light/about', os.path.join(out, 'light', 'shots', '07-about.png'))])
            self.assertEqual(ui_tour.pictures_of(fits[:1], {'light': {'fit': [], 'read': [], 'icon': [], 'ink': [],
                                                                      'brand': []}}, out), [])
        finally:
            shutil.rmtree(out)

    def test_a_picture_comes_back_from_its_lines(self):
        import base64
        import contextlib
        import io
        data = bytes(range(256)) * 40
        out = tempfile.mkdtemp()
        try:
            path = os.path.join(out, 'p.png')
            with open(path, 'wb') as f:
                f.write(data)
            text = io.StringIO()
            with contextlib.redirect_stdout(text):
                ui_tour.print_picture('dark/about', path)
        finally:
            shutil.rmtree(out)
        lines = text.getvalue().splitlines()
        self.assertEqual(lines[0], '::group::picture dark/about')
        self.assertEqual(lines[-2:], ['PICTURE dark/about END', '::endgroup::'])
        parts = [line.split(' ') for line in lines[1:-2]]
        self.assertEqual([int(p[2]) for p in parts], list(range(len(parts))))
        self.assertGreater(len(parts), 1)
        self.assertEqual(base64.b64decode(''.join(p[3] for p in parts)), data)


class PageTest(unittest.TestCase):

    def setUp(self):
        self.out = tempfile.mkdtemp()

    def tearDown(self):
        shutil.rmtree(self.out)

    def test_light_and_dark_side_by_side_with_words_escaped(self):
        light = ui_tour.parse_log('STARTED\nSHOT 01-about.png\trevAbout\tAbout <OXTB7>\n'
                                  'FIT about\tfield "x"\t<b>3 lines</b> in 2\nDONE\n')
        dark = ui_tour.parse_log('STARTED\nSHOT 01-about.png\trevAbout\tAbout <OXTB7>\n'
                                 'SHOT 02-ask.png\task\tAsk\nDONE\n')
        ui_tour.write_page(self.out, {'light': light, 'dark': dark}, 'Shots & more')
        page = text(os.path.join(self.out, 'index.html'))
        self.assertIn('<title>Shots &amp; more</title>', page)
        self.assertIn('src="light/shots/01-about.png"', page)
        self.assertIn('src="dark/shots/01-about.png"', page)
        self.assertIn('About &lt;OXTB7&gt;', page)
        self.assertIn('&lt;b&gt;3 lines&lt;/b&gt; in 2', page)
        self.assertNotIn('<b>3', page)
        # a window pictured in one appearance only
        self.assertIn('(not pictured)', page)
        self.assertLess(page.index('<h2>about</h2>'), page.index('<h2>ask</h2>'))

    def test_shot_name(self):
        self.assertEqual(ui_tour.shot_name('07-preferences-general.png'), 'preferences-general')

    def test_summary_names_what_is_new_and_what_is_gone(self):
        run = ui_tour.parse_log('STARTED\nSTEP a ok\nSTEP b FAILED x\nSHOT 01-a.png\ts\tt\n')
        out = ui_tour.summary({'light': run}, ['FIT\tlinux\ta\tb'], ['BRAND\tx\ty\tRev'], ['trouble'])
        self.assertIn('- light: 1 of 2 steps, 1 pictures, 0 script errors, did not finish', out)
        self.assertIn('- trouble', out)
        self.assertIn('not in the baseline: `FIT | linux | a | b`', out)
        self.assertIn('take it out of the baseline): `BRAND | x | y | Rev`', out)

    def test_a_new_finding_says_what_was_found(self):
        # (a CI log shows the summary, not the pictures' page)
        run = ui_tour.parse_log('STARTED\nFIT s\tbutton "b" (3)\tthe bottoms of its words are cut: 9 of 20 pixels show\n'
                                'READ s\tfield "f" (2)\t\nDONE\n')
        what = ui_tour.details(run, 'linux')
        self.assertEqual(what, {'FIT\tlinux\ts\tbutton "b" (3)': 'the bottoms of its words are cut: 9 of 20 pixels show'})
        new = ui_tour.findings(run, 'linux')
        out = ui_tour.summary({'light': run}, new, [], [], what)
        self.assertIn('- not in the baseline: `FIT | linux | s | button "b" (3)`: the bottoms of its words are cut', out)
        self.assertIn('- not in the baseline: `READ | linux | s | field "f" (2)`\n', out)
        # the key, which the baseline lists, is as it was
        self.assertEqual(new[0], 'FIT\tlinux\ts\tbutton "b" (3)')

    def test_the_summary_names_the_fonts(self):
        run = ui_tour.parse_log('STARTED\nDONE\n')
        out = ui_tour.summary({'light': run}, [], [], [], {}, ['Helvetica: x.ttf: "X" "Regular"'])
        self.assertIn('- font for Helvetica: x.ttf: "X" "Regular"', out)
        self.assertNotIn('font for', ui_tour.summary({'light': run}, [], [], []))
        # only where fontconfig picks them
        self.assertEqual(ui_tour.font_matches(platform='win32'), [])
        self.assertEqual(ui_tour.font_matches(platform='darwin'), [])

    def test_a_cut_check_box_says_its_font(self):
        with open(ui_tour.SCRIPT, encoding='utf-8') as f:
            src = f.read()
        self.assertIn('"pixels show (" & the effective textFont of pButton && the effective textSize of pButton', src)


class FirstStartTest(unittest.TestCase):
    """Each run starts from no preferences, and the user's come back"""

    def setUp(self):
        self.home = tempfile.mkdtemp()
        self.prefs = os.path.join(self.home, '.runrev', 'preferences')

    def tearDown(self):
        shutil.rmtree(self.home)

    def write(self, name, words):
        with open(os.path.join(self.prefs, name), 'w') as f:
            f.write(words)

    def read(self, name):
        with open(os.path.join(self.prefs, name)) as f:
            return f.read()

    def test_the_users_preferences_are_set_aside_and_put_back(self):
        os.makedirs(self.prefs)
        self.write('oxtb7.rev', 'the user\'s')
        with ui_tour.first_start(self.prefs):
            self.assertFalse(os.path.exists(self.prefs))
            os.makedirs(self.prefs)
            self.write('oxtb7.rev', 'the run\'s')
        self.assertEqual(self.read('oxtb7.rev'), 'the user\'s')
        self.assertEqual(os.listdir(os.path.dirname(self.prefs)), ['preferences'])

    def test_put_back_when_the_run_fails(self):
        os.makedirs(self.prefs)
        self.write('oxtb7.rev', 'the user\'s')
        with self.assertRaises(ValueError):
            with ui_tour.first_start(self.prefs):
                os.makedirs(self.prefs)
                raise ValueError('the IDE did not start')
        self.assertEqual(self.read('oxtb7.rev'), 'the user\'s')

    def test_a_user_with_none_is_left_with_none(self):
        with ui_tour.first_start(self.prefs):
            os.makedirs(self.prefs)
            self.write('oxtb7.rev', 'the run\'s')
        self.assertFalse(os.path.exists(self.prefs))

    def test_a_folder_left_by_a_killed_run_is_never_overwritten(self):
        os.makedirs(self.prefs)
        os.makedirs(self.prefs + '.oxtb7-ui-tour-kept')
        with self.assertRaises(RuntimeError):
            with ui_tour.first_start(self.prefs):
                pass
        self.assertTrue(os.path.isdir(self.prefs + '.oxtb7-ui-tour-kept'))
        self.assertTrue(os.path.isdir(self.prefs))

    def test_the_folder_is_the_ides(self):
        # home.rev's revInternal__SetupPaths
        folder = ui_tour.preferences_folder()
        if sys.platform == 'win32':
            self.assertTrue(folder.endswith(os.path.join('RunRev', 'Preferences')))
        elif sys.platform == 'darwin':
            self.assertTrue(folder.endswith(os.path.join('Library', 'Preferences', 'RunRev')))
        else:
            import pwd
            self.assertEqual(folder, os.path.join(pwd.getpwuid(os.getuid()).pw_dir, '.runrev', 'preferences'))
        with open(os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'home.rev'), 'rb') as f:
            home = f.read()
        self.assertIn(b'put the folder & slash & ".runrev/preferences" into sPreferencesPath', home)
        self.assertIn(b'put specialFolderPath(0x001a) & "/RunRev/Preferences" into sPreferencesPath', home)
        self.assertIn(b'put specialFolderPath("Preferences") & "/RunRev" into sPreferencesPath', home)

    def test_every_run_is_a_first_start(self):
        source = text(os.path.join(ROOT, 'tools', 'ci', 'ui_tour.py'))
        start = source.index('def run_tour(')
        body = source[start:source.index('\ndef ', start + 1)]
        self.assertIn('with first_start(preferences_folder()):', body)
        self.assertLess(body.index('first_start'), body.index('run_ide('))


class TourScriptTest(unittest.TestCase):
    """The tour's script, its baseline and ui_tour.py agree"""

    def setUp(self):
        self.script = text(TOUR)

    def test_every_step_has_its_handler(self):
        steps = tour_constant('kSteps').split(',')
        self.assertGreater(len(steps), 15)
        self.assertEqual(len(steps), len(set(steps)))
        for step in steps:
            self.assertRegex(self.script, r'(?m)^on tour_%s$' % step.replace('-', '_'), step)

    def test_it_is_a_script_only_stack_the_ide_can_open(self):
        self.assertTrue(self.script.startswith('script "oxtbUiTour"\n'))
        # the engine's compiler takes ASCII only in a script-only stack
        self.assertTrue(all(ord(c) < 128 for c in self.script))
        for name in ('OXTB7_TOUR_OUT', 'OXTB7_TOUR_LOG', 'OXTB7_TOUR_ONLY', 'OXTB7_TOUR_WORK'):
            self.assertIn('$' + name, self.script)
            self.assertIn(name, text(ui_tour.__file__))

    def test_it_writes_the_lines_ui_tour_reads(self):
        for word in ('STARTED', 'DONE', 'STEP', 'ERROR', 'SHOT', 'BRAND', 'FIT', 'READ', 'ICON', 'INK', 'INFO'):
            self.assertRegex(self.script, r'tourRecord "%s\b' % word, word)

    def test_a_lists_selected_line_must_read_on_its_hilite(self):
        # a picture of the selected line's words, the hilite its commonest
        # lightness and the words the farthest from it
        check = self.script[self.script.index('command tourReadCheck'):self.script.index('end tourReadCheck')]
        self.assertIn('the hilitedLines of pField', check)
        self.assertIn('the formattedRect of word 1 to -1 of line tLine of pField', check)
        # (a rect of a stack is refused under -ui, so the whole card is
        # taken, as tourShot takes it, and read within the line's rect)
        self.assertIn('export snapshot from this card of stack (the short name of tStack) to tPicture as PNG', check)
        self.assertIn('put (y * tWidth + x) * 4 into i', check)
        self.assertIn('299 * byteToNum(byte i + 2 of tData) + 587 * byteToNum(byte i + 3 of tData)', check)
        self.assertIn('if tFar < kReadContrast then', check)
        self.assertEqual(int(re.search(r'^constant kReadContrast = (\d+)$', self.script, re.M).group(1)), 90)
        # every field the look reaches is checked
        self.assertIn('   tourReadCheck pShot, pField, pName\n', self.script)

    def test_an_icon_must_show_on_what_it_is_drawn_on(self):
        # a button that is its icon alone, read where the engine draws the
        # icon in a picture of its card, once a card
        check = self.handler('tourIconFar')
        self.assertIn('if the icon of pButton is 0 then return empty', check)
        self.assertIn('if not the enabled of tObject then return empty', check)
        self.assertIn('the width of pButton > kIconMost or the height of pButton > kIconMost', check)
        self.assertIn('put tourIconSize(pButton) into tSize', check)
        self.assertIn('item 1 of the loc of pButton - item 1 of tSize div 2', check)
        self.assertIn('   tourCardPicture pShot, pButton\n   return tourFarIn(tRect)\n', check)
        picture = self.handler('tourCardPicture')
        self.assertIn('if sIconShot is pShot then exit tourCardPicture', picture)
        self.assertIn('export snapshot from this card of stack (the short name of tStack) to tPicture as PNG', picture)
        far = self.handler('tourFarIn')
        self.assertIn('299 * byteToNum(byte i + 2 of sIconData) + 587 * byteToNum(byte i + 3 of sIconData)', far)
        self.assertIn('if tFace is empty or tCount[k] > tCount[tFace] then put k into tFace', far)
        self.assertIn('put max(tFar, abs(k - tFace)) into tFar', far)
        record = self.handler('tourIconCheck')
        # (0 apart: one lightness all through, which draws nothing there)
        self.assertIn('if tFar is an integer and tFar > 0 and tFar < kIconContrast then', record)
        self.assertEqual(int(re.search(r'^constant kIconContrast = (\d+)$', self.script, re.M).group(1)), 45)
        self.assertEqual(int(re.search(r'^constant kIconMost = (\d+)$', self.script, re.M).group(1)), 64)
        # a new card's picture is taken for the first icon of each look
        self.assertIn('   put empty into sIconShot\n', self.handler('tourLook'))
        # every button the look reaches with no words is checked
        button = self.handler('tourLookButton')
        self.assertIn('   if not the showName of pButton then\n      tourIconCheck pShot, pButton, pName\n', button)
        # the icon is found where the engine finds it: its stack, that
        # stack's main stack and substacks, then each main stack's
        size = self.handler('tourIconSize')
        self.assertIn('put tStack & return & tMain & return & the substacks of stack tMain into tStacks', size)
        self.assertIn('repeat for each line tMain in the mainStacks', size)

    def test_words_must_stand_out_from_what_they_are_drawn_on(self):
        # every control with words the look reaches: in the picture of its
        # card, where its words are, the farthest lightness from the
        # commonest (what they are drawn on)
        check = self.handler('tourInkCheck')
        self.assertIn('if not the enabled of tObject then exit tourInkCheck', check)
        self.assertIn('if word 1 of pControl is "button" and (the icon of pControl is not 0 '
                      'or the style of pControl is "menu") then exit tourInkCheck', check)
        self.assertIn('put tourWordsRect(pControl) into tRect', check)
        self.assertIn('tourCardPicture pShot, pControl', check)
        self.assertIn('put tourFarIn(tRect) into tFar', check)
        self.assertIn('if tFar is an integer and tFar < kInkContrast then', check)
        self.assertEqual(int(re.search(r'^constant kInkContrast = (\d+)$', self.script, re.M).group(1)), 90)
        look = self.handler('tourLookAt')
        self.assertIn('and tourHasWords(pControl) then\n      tourInkCheck pShot, pControl, tName\n', look)

    def test_stacks_a_user_makes_are_pictured_with_their_own_colours(self):
        # a white stack whose words have no colour (white on white in a
        # dark desktop is an INK), and one that sets its own, which keeps them
        self.assertIn('user-stacks', tour_constant('kSteps').split(','))

    def test_the_project_browser_is_opened_with_no_stack_open(self):
        # reported from an Intel Mac on 7.4.5: it stopped the application
        steps = tour_constant('kSteps').split(',')
        self.assertIn('project-browser-empty', steps)
        self.assertLess(steps.index('project-browser-empty'), steps.index('project-browser'))
        with open(TOUR, encoding='utf-8') as f:
            tour = f.read()
        step = tour[tour.index('on tour_project_browser_empty'):tour.index('end tour_project_browser_empty')]
        self.assertIn('delete stack tStack', step)
        self.assertIn('put revFilterStacksList(the mainStacks) into tLeft', step)
        self.assertIn('remove the script of tHook from front', step)

    def test_the_dictionarys_list_is_looked_at_each_time_it_opens(self):
        step = self.handler('tour_dictionary')
        self.assertEqual(step.count('tourHelp "Dictionary"'), 2)
        self.assertEqual(step.count('\n   tourDictionaryList\n'), 2)
        look = self.handler('tourDictionaryList')
        for words in ('has"', 'is not in the order of its keywords:"', 'shows"', 'has the column"'):
            self.assertIn('then throw "the Dictionary\'s list ' + words, look)
        # each system shows the list in the same order: the entries that are
        # only a sign ([], \ and ^) before the letters, where a Mac's engine
        # would sort them after
        self.assertIn('set the caseSensitive to true\n   sort lines of tSorted by toLower(each)\n', look)
        self.assertNotIn('the platform', look)
        # and it says which row is wrong
        self.assertIn('keywords:" && tourLineThatDiffers(tWords, tSorted)', look)

    def test_the_dictionary_keeps_its_rows_and_its_tree(self):
        # they were deleted and made again for each search and each opening
        step = self.handler('tour_dictionary')
        self.assertIn('put tourDictionaryParts() into tParts\n', step)
        self.assertEqual(step.count('if tourDictionaryParts() is not tParts then throw "the Dictionary made its rows or its tree again'), 2)
        parts = self.handler('tourDictionaryParts')
        self.assertIn('ColumnControlOfIndex(', parts)
        self.assertIn('if the cBranch of group id tId of tTree is true then put comma & tId after tParts', parts)

    def test_the_line_numbers_are_looked_at_far_down_a_script(self):
        # on Linux they were a pixel further from their line with each line
        self.assertIn('script-editor-lines', tour_constant('kSteps').split(','))
        step = self.handler('tour_script_editor_lines')
        self.assertIn('repeat with i = 1 to 1200\n', step)
        self.assertIn('repeat for each item tScroll in "0,100000,7000"\n', step)
        look = self.handler('tourLineNumbers')
        # (the lines of pNumbers would be those of the field's id: one)
        self.assertIn('put the text of pNumbers into tText', look)
        self.assertNotRegex(look, r'the number of lines of p|(?<!formattedTop of )line i of p')

    def test_a_part_of_the_screen_is_pictured_with_windows_open(self):
        # on Windows 7.4.5 this stopped the engine once a stack had a window
        self.assertIn('screen-snapshot', tour_constant('kSteps').split(','))
        step = self.handler('tour_screen_snapshot')
        self.assertIn('go stack kSample', step)
        self.assertIn('export snapshot from rect "40,40,140,100" to tData as PNG', step)
        self.assertIn('throw "no picture of a part of the screen:"', step)
        with open(os.path.join(ROOT, 'engine', 'src', 'w32dcs.cpp'), encoding='utf-8') as f:
            engine = f.read()
        check = engine[engine.index('static bool WindowsIsCompositionEnabled'):]
        check = check[:check.index('\n}\n')]
        # the function it calls is taken whether or not the library was
        # already loaded for the dark title bar
        self.assertIn('WindowsLoadDwmApi();\n\tif (s_dwm_is_composition_enabled == NULL)\n\t\treturn false;', check)

    def test_the_summary_says_how_long_the_start_and_the_steps_took(self):
        # an Intel Mac waited 2 to 3 minutes at "Loading Application Overview..."
        timing = {'start': 95, 'steps': [('toolbar', 2), ('plugins', 40), ('about', 1)],
                  'slow_start': [ui_tour.innermost(['    +   ! 2 main', '    +   !  : 2 MCStack::openrect'])]}
        lines = ui_tour.timing_lines('light', timing)
        self.assertIn('started the tour after 95 s', lines[0])
        self.assertIn('plugins 40 s, toolbar 2 s', lines[0])
        self.assertIn('had not started the tour', lines[1])
        self.assertEqual(lines[2].strip(), '2 main')
        self.assertEqual(lines[3].strip(), '2 MCStack::openrect')
        self.assertEqual(ui_tour.innermost(['a', 'b', 'c'], most=2), ['b', 'c'])
        self.assertEqual(ui_tour.timing_lines('light', None), [])
        self.assertEqual(ui_tour.timing_lines('light', {'start': None, 'steps': []}), [])

    def test_the_tour_can_start_the_engine_as_an_intel_mac_does(self):
        self.assertEqual(ui_tour.ide_command('ide', intel=True, platform='darwin')[:2], ['arch', '-x86_64'])
        self.assertEqual(ui_tour.ide_command('ide', intel=True, platform='linux')[0], 'ide')
        self.assertEqual(ui_tour.ide_command('ide', intel=False, platform='darwin')[0], 'ide')
        with open(os.path.join(ROOT, '.github', 'workflows', 'build-mac.yml'), encoding='utf-8') as f:
            workflow = f.read()
        step = workflow[workflow.index('- name: IDE screenshots, as an Intel Mac'):]
        step = step[:step.index('\n\n')]
        self.assertIn('--intel', step)
        self.assertIn('project-browser-empty', step)
        self.assertNotIn('continue-on-error', step)
        step = self.handler('tour_user_stacks')
        self.assertIn('tourUserStack "oxtbUiTourWhite", "255,255,255", empty', step)
        self.assertIn('tourUserStack "oxtbUiTourOwn", "200,30,30", "255,255,0"', step)
        self.assertIn('tourShot "oxtbUiTourWhite", "user-stacks-white"', step)
        self.assertIn('throw "a stack\'s own colours changed"', step)
        made = self.handler('tourUserStack')
        for line in ('set the style of button "Check" to "checkbox"',
                     'set the style of button "Radio" to "radioButton"',
                     'set the opaque of field "Words" to false'):
            self.assertIn(line, made)

    def handler(self, name):
        start = re.search(r'^(?:on|command|function) %s\b' % name, self.script, re.M).start()
        return self.script[start:self.script.index('end %s' % name, start)]

    def test_an_inspector_section_is_chosen_as_a_user_chooses_it(self):
        # menuHistory gives the Section menu the section's label and sends
        # menuPick; a menuPick sent alone left the label of the first
        step = self.handler('tourInspectorSections')
        self.assertIn('set the menuHistory of button "Section" of this card of stack tPalette to tLine', step)
        self.assertNotIn('send "menuPick" && quote & tSection', step)

    def test_the_inspector_is_pictured_for_each_kind_of_object(self):
        # the button's pictures keep their old names, which the baseline
        # names; the card's and the stack's open from the Object menu as a
        # user opens them, with nothing selected for the stack
        steps = tour_constant('kSteps').split(',')
        for name, control, item, prefix in (
                ('tour_inspector', '"button" && quote & "Hello" & quote', 'Object Inspector', 'inspector-'),
                ('tour_field_inspector', '"field" && quote & "Words" & quote', 'Object Inspector', 'field-inspector-'),
                ('tour_image_inspector', '"image" && quote & "Picture" & quote', 'Object Inspector', 'image-inspector-'),
                ('tour_card_inspector', 'empty', 'Card Inspector', 'card-inspector-'),
                ('tour_stack_inspector', 'empty', 'Stack Inspector', 'stack-inspector-')):
            self.assertIn(name[len('tour_'):].replace('_', '-'), steps)
            self.assertIn('tourInspectorSections %s, "%s", "%s"\n' % (control, item, prefix), self.handler(name))
        sections = self.handler('tourInspectorSections')
        self.assertIn('if pControl is empty then\n      select empty\n', sections)
        self.assertIn('send "menuPick" && quote & pItem & quote to button "Object" of stack "revMenubar"', sections)
        self.assertIn('tourShot tPalette, pPrefix & tourFileName(tSection)', sections)

    def test_the_script_error_window_is_pictured_for_a_real_error(self):
        # as the IDE's errorDialog opens it, for the lines the engine gives
        # for a call of a function no script has
        step = self.handler('tour_error_display')
        self.assertIn('error-display', tour_constant('kSteps').split(','))
        self.assertIn('put "219,1,7,tourNoSuchHandler" & return & "353,0,0," & tButton into tError', step)
        self.assertIn('set the executionError of stack "revErrorDisplay" to tError', step)
        self.assertIn('modeless "revErrorDisplay"', step)
        self.assertLess(step.index('tourShot "revErrorDisplay", "error-display"'), step.index('close stack "revErrorDisplay"'))

    def test_a_control_past_the_edge_is_found_by_what_is_drawn_of_it(self):
        # a check box wider than its window, its words inside it, is drawn
        # inside it (the Inspector's "Find command ignores")
        look = self.handler('tourLookAt')
        self.assertIn('if tDrawn is not empty and (item 3 of tDrawn > pWidth + 2 or item 4 of tDrawn > pHeight + 2)', look)
        self.assertNotIn('the right of pControl > pWidth', look)

    def test_a_check_box_that_cuts_the_bottoms_of_its_words_is_found(self):
        # every check box and radio button with one line of words: its
        # words counted in a copy as tall as it and in one 20 pixels taller
        look = self.handler('tourLookButton')
        self.assertIn('if the style of pButton is among the items of "checkbox,radioButton" '
                      'and the number of lines of tLabel is 1 then\n'
                      '      tourDescentCheck pShot, pButton, pName', look)
        check = self.handler('tourDescentCheck')
        self.assertIn('put tourLabelInk(pButton, 0) into tTight', check)
        self.assertIn('put tourLabelInk(pButton, 20) into tRoomy', check)
        self.assertIn('if tTight < tRoomy - 2 then\n      tourRecord "FIT" && pShot', check)
        # the copy is drawn black on white in the IDE's font for it, in a
        # stack no one sees, so a dark IDE counts the same pixels
        ink = self.handler('tourLabelInk')
        for line in ('create invisible stack kDescent',
                     'set the textFont of tCopy to the effective textFont of pButton',
                     'set the textSize of tCopy to the effective textSize of pButton',
                     'set the textStyle of tCopy to the effective textStyle of pButton',
                     'set the foregroundColor of tCopy to "0,0,0"',
                     'set the backgroundColor of stack kDescent to "255,255,255"',
                     'set the rect of tCopy to 0, 0, the width of pButton, the height of pButton + pMore',
                     'delete tCopy'):
            self.assertIn(line, ink)
        self.assertLess(ink.index('lock messages'), ink.index('copy pButton to tCard'))
        # and the stack goes once a window is looked through, before the
        # next window opens (the Message Box named it as its stack)
        look = self.handler('tourLook')
        self.assertLess(look.index('tourOverlaps pShot'), look.index('tourDescentDone'))
        self.assertIn('delete stack kDescent', self.handler('tourDescentDone'))
        run = self.handler('tourRun')
        self.assertLess(run.index('tourDescentDone'), run.index('tourRecord "DONE"'))
        self.assertEqual(tour_constant('kDescent'), 'OXTB7 Tour Descent')

    def test_a_modal_window_from_a_menu_is_pictured_while_it_waits(self):
        # the message that pictures and closes it is sent before the menu
        # opens it, so a modal one (Replicate) is pictured and closed, and
        # the tour goes on
        window = self.handler('tourMenuWindow')
        self.assertLess(window.index('send "tourShotWindow"'), window.index('send "menuPick"'))
        shot = self.handler('tourShotWindow')
        self.assertLess(shot.index('tourShot pStack, pShot'), shot.index('close stack pStack'))
        self.assertIn('tourMenuWindow "Edit", "Replicate...", "revReplicate", "replicate"', self.handler('tour_replicate'))
        self.assertIn('tourMenuWindow "Development", "Plugins|Plugin Settings", "revPlugInEditor", "plugin-settings"',
                      self.handler('tour_plugin_settings'))

    def test_the_dictionary_is_pictured_with_an_entry(self):
        step = self.handler('tour_dictionary')
        self.assertIn('tourShot "revDictionary", "dictionary"\n', step)
        self.assertIn('send "setSearch answer" to tCard', step)
        self.assertIn('if tData["Keyword"] is not "answer" then throw', step)
        self.assertIn('dispatch "dataGridSelectedChanged" to tCard with the dgHilitedIndexes of tGrid', step)
        self.assertIn('tourShot "revDictionary", "dictionary-entry"', step)

    def test_table_cells_and_scrolled_content_are_not_cut_words(self):
        # a data grid's cells are cut at their column's width, and a
        # scrolling group's content runs past the window by design
        look = self.handler('tourLookField')
        self.assertIn('if the long name of pField contains "group" && quote & "dgList" & quote then exit tourLookField', look)
        self.assertLess(look.index('tourBrandCheck'), look.index('dgList'))
        self.assertLess(look.index('tourReadCheck'), look.index('dgList'))
        edge = self.handler('tourLookAt')
        self.assertIn('and not tourInScroller(pControl) then', edge)
        scroller = self.handler('tourInScroller')
        self.assertIn('if the vScrollbar of tOwner or the hScrollbar of tOwner then return true', scroller)

    def test_words_under_a_control_in_front_of_them_are_found(self):
        # the rects were read with the comma as the item delimiter, so
        # "item 2" of a tab-separated line was a word of its owner and no
        # two controls were ever found on each other
        look = self.handler('tourLookAt')
        self.assertIn('put tourWordsRect(pControl) into tWords', look)
        self.assertIn('put tourDrawnRect(pControl) into tDrawn', look)
        self.assertIn('& tDrawn & return after sWorded', look)
        self.assertIn('repeat for each line tLine in tourOverlapsIn(sWorded)', self.handler('tourOverlaps'))
        overlaps = self.handler('tourOverlapsIn')
        self.assertIn('set the itemDelimiter to tab', overlaps)
        self.assertNotIn('comma', overlaps)
        self.assertIn('if tourOverlapBy(item 2 of tA, item 4 of tB) > 2 then', overlaps)
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', 'ui-tour-look.livecodescript')))

    def test_words_cut_by_the_windows_left_edge_are_found(self):
        look = self.handler('tourLookAt')
        self.assertIn('if tWords is not empty and item 1 of tWords < -1 and item 3 of tWords > 1', look)

    def test_a_label_is_measured_by_what_its_locked_groups_show(self):
        shown = self.handler('tourShownWidth')
        self.assertIn('if the lockLoc of tOwner and not (the vScrollbar of tOwner or the hScrollbar of tOwner) then', shown)
        button = self.handler('tourLookButton')
        self.assertIn('put tourShownWidth(pButton) into tHas', button)
        self.assertIn('if tNeeds > tHas + 2 then', button)
        self.assertIn('put tourShownWidth(pField) - the borderWidth of pField into tHas', self.handler('tourLookField'))

    def test_the_message_boxs_other_cards_are_pictured(self):
        box = self.handler('tour_message_box')
        self.assertIn('Global Variables,pendingMessages,frontScripts,backScripts', box)
        self.assertIn('send "mouseUp" to button tCard of tGroup', box)

    def test_the_message_box_is_closed_before_the_menu_opens_it(self):
        # the menu item closes a box that is open and in front
        box = self.handler('tour_message_box')
        self.assertLess(box.index('if the mode of stack "Message Box" is not 0 then\n      close stack "Message Box"'),
                        box.index('send "menuPick"'))

    def test_the_message_box_is_pictured_with_a_line_and_its_result(self):
        box = self.handler('tour_message_box')
        # typed before the first picture and the Multiple Lines one, and
        # taken away before the box closes
        self.assertLess(box.index('tourMessageWords true'), box.index('tourShot "Message Box", "message-box"'))
        self.assertIn('if tCard is "Multiple Lines" then tourMessageWords true', box)
        self.assertLess(box.index('tourMessageWords false'), box.rindex('close stack "Message Box"'))
        words = self.handler('tourMessageWords')
        self.assertIn('repeat for each item tCard in "Single Line,Multiple Lines"', words)
        # without its handlers, as a script would not type
        self.assertIn('lock messages', words)
        self.assertIn('put kTourMessage into field "Message Field" of card tCard of stack "Message Box"', words)
        self.assertEqual(tour_constant('kTourMessage'), 'put 6 * 7')

    def test_the_error_window_is_pictured_once_its_error_is_older(self):
        step = self.handler('tour_error_display')
        # its own 20-second timer cancelled, then sent at once: with none
        # pending, revLineColors greys the newest error
        self.assertLess(step.index('tourCancelPending "revLineColors"'),
                        step.index('send "revLineColors" to this card of stack "revErrorDisplay"'))
        self.assertLess(step.index('select empty'), step.index('tourShot "revErrorDisplay", "error-display-older"'))
        self.assertIn('if item 3 of tLine is pMessage then cancel item 1 of tLine', self.handler('tourCancelPending'))
        with open(os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'palettes', 'reverrordisplay.rev'), 'rb') as f:
            window = f.read()
        self.assertTrue(b'repeat for each line l in the pendingMessages\n      if "revLineColors" is in l then add 1 to tTotal'
                        in window)

    def test_script_errors_go_to_the_log_not_a_dialog(self):
        self.assertIn('on errorDialog', self.script)
        self.assertIn('on tourScriptError', self.script)
        self.assertIn('tourRecord "ERROR"', self.script)

    def test_the_brand_words_are_liveCodes_and_oxt_lites(self):
        words = tour_constant('kBrandWords').split(',')
        for word in ('LiveCode', 'Revolution', 'RunRev', 'OXT Lite', 'OpenXTalk Lite', 'Rev'):
            self.assertIn(word, words)
        for word in words:
            self.assertNotIn('OXTB7', word)
            self.assertNotIn('OpenXTalk Beyond', word)


class BaselineTest(unittest.TestCase):

    def setUp(self):
        self.lines = ui_tour.read_baseline()

    def test_every_line_is_a_finding_as_the_tour_prints_it(self):
        words = tour_constant('kBrandWords').split(',')
        for line in self.lines:
            fields = line.split('\t')
            if fields[0] == 'BRAND':
                self.assertEqual(len(fields), 4, line)
                self.assertIn(fields[3], words, line)
            else:
                self.assertIn(fields[0], ('FIT', 'READ', 'ICON', 'INK'), line)
                self.assertEqual(len(fields), 4, line)
                self.assertIn(fields[1], ('linux', 'windows', 'macos'), line)
        self.assertEqual(len(self.lines), len(set(self.lines)))

    def test_the_windows_it_names_are_the_tours(self):
        # a window's picture is named by tourFileName from a step's name
        # (and a menu's, a pane's or a card's); each starts with one
        steps = tour_constant('kSteps').split(',') + ['menu']
        for line in self.lines:
            window = line.split('\t')[1 if line.startswith('BRAND') else 2]
            self.assertTrue(any(window == s or window.startswith(s + '-') for s in steps), line)

    def test_liveCodes_name_is_kept_only_where_it_is_the_right_one(self):
        # the About box's copyright and credits, LiveCode 7.1.4's release
        # notes in the Help menu, the names of libraries a stack's
        # settings keep, and the Script Editor's colour scheme a user's
        # preferences keep by name; any other is a window still LiveCode's.
        # (The Resource Center's tutorials name OXTB7 since they were
        # given its words, Hangman's, which the tour pictures, included,
        # and so do the notes of Navigator, the plugin Geoff Canyon wrote.)
        brand = sorted(tuple(l.split('\t')[1:3]) for l in self.lines if l.startswith('BRAND'))
        self.assertEqual(brand, sorted([
            ('about', 'field "Copyright" (1)'),
            ('about', 'field "Credits" (3)'),
            ('about', 'field "Credits" (3)'),
            ('menu-Help', 'menu "Help"'),
            ('preferences-script-editor', 'button "Colorization Scheme" (10)'),
            ('standalone-settings-general', 'field "scriptlibraries" (4)'),
            ('toolbar', 'button "Help" (10)')]))


class WorkflowTest(unittest.TestCase):

    def step(self, name, title='IDE screenshots, light and dark'):
        workflow = text(os.path.join(WORKFLOWS, 'build-%s.yml' % name))
        at = workflow.index('- name: %s' % title)
        end = workflow.find('\n      - name:', at + 1)
        return workflow[at:end if end > 0 else len(workflow)]

    def test_linux_x86_64_takes_the_pictures_under_xvfb_and_keeps_them(self):
        step = self.step('linux')
        self.assertIn("if: matrix.arch == 'x86_64'", step)
        self.assertIn('xvfb-run', step)
        self.assertIn('tools/ci/ui_tour.py OXTB7-linux-${{ matrix.arch }}', step)
        self.assertIn('--out ide-screenshots', step)
        # Linux's findings are in the baseline, so a new one fails the build
        self.assertNotIn('continue-on-error', step)
        upload = self.step('linux', 'Upload the IDE screenshots')
        self.assertIn("if: always() && matrix.arch == 'x86_64'", upload)
        self.assertIn('name: ide-screenshots-linux-${{ matrix.arch }}', upload)
        self.assertIn('path: ide-screenshots', upload)

    def test_windows_x64_takes_them_in_a_dark_desktop(self):
        step = self.step('windows')
        self.assertIn("if: matrix.arch == 'x64'", step)
        self.assertIn('--dark-desktop', step)
        self.assertIn('tools/ci/ui_tour.py OXTB7-windows-${{ matrix.arch }}', step)
        # Windows' findings are in the baseline: one that is not fails
        self.assertNotIn('continue-on-error', step)
        upload = self.step('windows', 'Upload the IDE screenshots')
        self.assertIn('name: ide-screenshots-windows-${{ matrix.arch }}', upload)

    def test_the_pictures_never_reach_a_release(self):
        release = text(os.path.join(WORKFLOWS, 'release.yml'))
        for pattern in re.findall(r'pattern: (\S+)', release):
            self.assertFalse('ide-screenshots'.startswith(pattern.rstrip('*')), pattern)


if __name__ == '__main__':
    unittest.main()
