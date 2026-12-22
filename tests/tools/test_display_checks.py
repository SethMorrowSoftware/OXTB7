"""tools/ci/display_checks.py: the engine checks that need a real window."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))
import display_checks  # noqa: E402


class Judge(unittest.TestCase):
    def test_every_pass_then_done_passes(self):
        self.assertEqual(display_checks.judge(['PASS a', 'PASS b', 'DONE']), (True, []))

    def test_a_fail_fails(self):
        ok, problems = display_checks.judge(['PASS a', 'FAIL b', 'DONE'])
        self.assertFalse(ok)
        self.assertEqual(problems, ['FAIL b'])

    def test_no_done_fails(self):
        ok, problems = display_checks.judge(['PASS a'])
        self.assertFalse(ok)
        self.assertEqual(problems, ['the test did not finish'])

    def test_nothing_written_fails(self):
        self.assertFalse(display_checks.judge([])[0])


class Tests(unittest.TestCase):
    def test_there_are_tests_and_each_writes_its_results(self):
        names = [n for n in os.listdir(display_checks.TESTS) if n.endswith('.livecodescript')]
        self.assertTrue(names)
        for name in names:
            with open(os.path.join(display_checks.TESTS, name), encoding='utf-8') as f:
                text = f.read()
            self.assertIn('$OXTB7_TEST_OUT', text, name)
            self.assertIn('"DONE"', text, name)
            self.assertIn('quit', text, name)

    def test_the_engine_runs_with_a_display_not_ui(self):
        with open(os.path.join(ROOT, 'tools', 'ci', 'display_checks.py'), encoding='utf-8') as f:
            src = f.read()
        self.assertIn('subprocess.run([engine, script]', src)
        self.assertNotIn("'-ui'", src)


if __name__ == '__main__':
    unittest.main()
