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
