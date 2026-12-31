"""tools/ci/ide_checks.py: what a test's lines come to. A check that
needs text measured says SKIP where -ui measures none (Windows); a SKIP
anywhere else fails, so a test cannot go quiet where it can run."""

import glob
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import ide_checks  # noqa: E402

LINES = ['PASS one', 'SKIP two: this engine measures no text with -ui', 'PASS three', 'DONE']


class Judge(unittest.TestCase):
    def test_an_engine_that_crashed_after_its_test_fails_the_test(self):
        # scale-ticks passed its 7 checks and its engine died at "quit"
        self.assertEqual(ide_checks.crash_line(0), '')
        self.assertEqual(ide_checks.crash_line(1), '')
        self.assertEqual(ide_checks.crash_line(None), '')
        self.assertIn('crashed', ide_checks.crash_line(-11))
        self.assertIn('crashed', ide_checks.crash_line(255))
        self.assertIn('crashed', ide_checks.crash_line(0xC0000005))
        self.assertEqual(ide_checks.proc_code('the engine ended with -11'), -11)
        self.assertIsNone(ide_checks.proc_code('ran out of time'))

    def test_a_skip_is_taken_on_windows(self):
        failed, skipped = ide_checks.judge(LINES, 'win32')
        self.assertEqual(failed, [])
        self.assertEqual(skipped, [LINES[1]])

    def test_a_skip_fails_everywhere_else(self):
        for platform in ('linux', 'darwin', 'freebsd14'):
            failed, skipped = ide_checks.judge(LINES, platform)
            self.assertEqual(failed, [LINES[1]], platform)
            self.assertEqual(skipped, [], platform)

    def test_a_fail_fails_on_windows_too(self):
        lines = ['PASS one', 'FAIL two: got "1", wanted "2"', 'an engine error', 'DONE']
        failed, skipped = ide_checks.judge(lines, 'win32')
        self.assertEqual(failed, lines[1:3])
        self.assertEqual(skipped, [])


class TheTests(unittest.TestCase):
    def test_only_a_check_of_measured_text_can_skip(self):
        """a test writes SKIP only through skip, and reaches skip only
        when textIsMeasured() says no"""
        some = 0
        for path in glob.glob(os.path.join(ROOT, 'tests', 'ide', '*.livecodescript')):
            with open(path, encoding='utf-8') as f:
                text = f.read()
            name = os.path.basename(path)
            self.assertLessEqual(text.count('"SKIP"'), 1, name)
            if '"SKIP"' not in text:
                self.assertIsNone(re.search(r'^\s*skip ', text, re.M), name)
                continue
            some += 1
            self.assertIn('return measureText("Words to measure", me) > 0', text, name)
            lines = text.split('\n')
            for at, line in enumerate(lines):
                if re.match(r'\s*skip "?', line) and not line.startswith('command'):
                    before = [earlier.strip() for earlier in lines[at - 3:at]]
                    self.assertIn('else', before[-1], '%s line %d' % (name, at + 1))
                    self.assertTrue(any(b.startswith('if textIsMeasured() then') for b in before),
                                    '%s line %d' % (name, at + 1))
        self.assertGreater(some, 0)


if __name__ == '__main__':
    unittest.main()


class TheStartTest(unittest.TestCase):
    """tools/ci/ide_smoke.py: an IDE that does not come back is asked what
    it is doing (the About box has now and then not opened in time)"""

    def test_a_hung_ide_is_sampled_on_macos_only(self):
        import ide_smoke
        self.assertEqual(ide_smoke.where_it_is(1, platform='linux'), '')
        self.assertEqual(ide_smoke.where_it_is(1, platform='win32'), '')
        self.assertGreater(ide_smoke.IDE_TIMEOUT, ide_smoke.SAMPLE_BEFORE + 60)

    def test_it_looks_once_the_toolbar_and_the_palette_have_their_places(self):
        # on an emulated Raspberry Pi Zero it looked before that, and said
        # that the toolbar's buttons overlap
        import ide_smoke
        report = re.search(r'\non smokeReport\n.*?\nend smokeReport\n', ide_smoke.SMOKE_SCRIPT, re.S).group(0)
        waited = re.findall(r'the pendingMessages contains ",(\w+),"', report)
        with open(os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'libraries', 'oxtbtoolbar.livecodescript'),
                  encoding='utf-8') as f:
            sent = re.findall(r'^ *send "(\w+)" to me in 0 milliseconds$', f.read(), re.M)
        self.assertEqual(sorted(waited), sorted(sent))
        self.assertLess(report.index('pendingMessages'), report.index('OXTB7_SMOKE_OUT'))

    def test_the_users_folder_is_made(self):
        import ide_smoke
        made = '%s\nfolder\nPlugins\nExternals\n'
        for path in ('/home/pi/my_oxtb', 'C:/Users/pi/Documents/My OXTB', '/Users/pi/Documents/My OXTB'):
            self.assertEqual(ide_smoke.check_folder(made % path), [], path)
            # 7.4.5: the path alone
            self.assertEqual(ide_smoke.check_folder(path + '\n'),
                             ["the IDE did not make the user's folder " + path + end
                              for end in ('', '/Plugins', '/Externals')])
        self.assertEqual(ide_smoke.check_folder('/home/pi/my_oxtb\nfolder\nExternals\n'),
                         ["the IDE did not make the user's folder /home/pi/my_oxtb/Plugins"])
        # OXT Lite 7's folder, or one chosen in Preferences, is used as it is
        self.assertEqual(ide_smoke.check_folder('/home/pi/my_oxtl\nfolder\n'), [])
        self.assertEqual(ide_smoke.check_folder(''), ["the IDE did not say where the user's folder is"])
        # (the look round the window waits for the toolbar; this does not
        # depend on it, but comes before what can stop the IDE)
        report = re.search(r'\non smokeReport\n.*?\nend smokeReport\n', ide_smoke.SMOKE_SCRIPT, re.S).group(0)
        self.assertLess(report.index('smokeFolder'), report.index('smokeToolbar'))

    def test_an_ide_that_ends_gives_its_log_and_code(self):
        import ide_smoke
        log, code = ide_smoke.run_ide(sys.executable, os.getcwd(), dict(os.environ, OXTB7_SMOKE_STACK='-V'))
        self.assertEqual(code, 0)
        self.assertIn('Python', log)
