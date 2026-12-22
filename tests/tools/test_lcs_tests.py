"""tools/ci/lcs_tests.py, which runs LiveCode 7's engine tests (tests/lcs)
in CI against a baseline: how it reads the runner's output and the
baseline, what fails the check, and that build-linux.yml runs it.

    python3 -m unittest discover -s tests/tools"""

import io
import os
import time
import re
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import lcs_tests  # noqa: E402

BAR = '=' * 64


def output(lines, summary='1 OF 4 TESTS FAILED'):
    """What the runner prints: its results, coloured as on a terminal
    (tput's colour, then its reset, which ends in a shift-in), then the
    summary unless it is None."""
    text = ''.join('\x1b[32m%s\x1b[m\x0f:  %s\n' % tuple(x.split(':  ', 1)) for x in lines)
    if summary:
        text += '%s\n%s\n\t1 expected failures\n%s\n' % (BAR, summary, BAR)
    return text


class ParseTest(unittest.TestCase):

    def test_every_outcome_with_the_terminal_codes(self):
        results, summary = lcs_tests.parse(output([
            'PASS:  core/logic/logic: TestAnd [8/8]',
            'FAIL:  core/network/network: TestNetwork4 [0/1]',
            'XFAIL:  trivial: TestTrivialBroken [0/1]',
            'SKIP:  core/files/files: TestRegistryKeys [3/3]']))
        self.assertTrue(summary)
        self.assertEqual(results, [('PASS', 'core/logic/logic: TestAnd'),
                                   ('FAIL', 'core/network/network: TestNetwork4'),
                                   ('XFAIL', 'trivial: TestTrivialBroken'),
                                   ('SKIP', 'core/files/files: TestRegistryKeys')])

    def test_a_failure_printed_twice_counts_once(self):
        # the runner lists a failed test again after the others
        results, _ = lcs_tests.parse(output(['FAIL:  a/b: TestX [0/1]', 'PASS:  a/b: TestY [1/1]',
                                             'FAIL:  a/b: TestX [0/1]']))
        self.assertEqual(results, [('FAIL', 'a/b: TestX'), ('PASS', 'a/b: TestY')])

    def test_every_summary_the_runner_prints(self):
        for summary in ('3 OF 2866 TESTS FAILED', 'All 2866 tests passed',
                        'All 2866 tests behaved as expected'):
            self.assertTrue(lcs_tests.parse(output(['PASS:  a: TestA [1/1]'], summary))[1], summary)
        self.assertFalse(lcs_tests.parse(output(['PASS:  a: TestA [1/1]'], None))[1])

    def test_the_summaries_are_the_runners(self):
        with open(os.path.join(ROOT, 'tests', 'lcs', '_testrunner.livecodescript'), encoding='utf-8-sig') as f:
            runner = f.read()
        self.assertIn('put "All" && tTotal && "tests passed" into tSummaryString', runner)
        self.assertIn('put "All" && tTotal && "tests behaved as expected" into tSummaryString', runner)
        self.assertIn('put pAnalysis["fail"] && "OF" && tTotal && "TESTS FAILED" into tSummaryString', runner)

    def test_other_lines_are_left_alone(self):
        results, summary = lcs_tests.parse('[stub] Loaded library: libpango-1.0.so.0\nnot ok - x\n')
        self.assertEqual(results, [])
        self.assertFalse(summary)


class BaselineTest(unittest.TestCase):

    def read(self, text):
        with tempfile.NamedTemporaryFile('w', suffix='.txt', delete=False, encoding='utf-8') as f:
            f.write(text)
        try:
            return lcs_tests.read_baseline(f.name)
        finally:
            os.remove(f.name)

    def test_entries_comments_and_maybes(self):
        known = self.read('# a comment\n\na/b: TestX  # why\n? c/d: TestY\n')
        self.assertEqual(known, {'a/b: TestX': False, 'c/d: TestY': True})

    def test_the_baseline_names_tests_that_exist(self):
        known = lcs_tests.read_baseline(lcs_tests.BASELINE)
        self.assertTrue(known)
        for name in known:
            path, test = name.split(': ')
            with open(os.path.join(ROOT, 'tests', 'lcs', path + '.livecodescript'), encoding='utf-8-sig') as f:
                self.assertRegex(f.read(), r'(?im)^\s*on %s\s*$' % re.escape(test), name)


class CompareTest(unittest.TestCase):

    def test_a_new_failure_and_a_fixed_entry(self):
        results = [('FAIL', 'a: TestNew'), ('FAIL', 'a: TestKnown'), ('PASS', 'a: TestFixed'),
                   ('PASS', 'a: TestMaybe'), ('XPASS', 'a: TestXpass')]
        known = {'a: TestKnown': False, 'a: TestFixed': False, 'a: TestMaybe': True,
                 'a: TestNotRun': False}
        new, fixed = lcs_tests.compare(results, known)
        self.assertEqual(new, ['a: TestNew', 'a: TestXpass'])
        # a "may fail" entry that passed, and one that did not run, stay
        self.assertEqual(fixed, ['a: TestFixed'])


class MainTest(unittest.TestCase):

    def main(self, status, out):
        engine = os.path.abspath(__file__)  # a file that exists
        with mock.patch.object(lcs_tests, 'run', lambda e, t: (status, out, '')), \
                mock.patch('sys.stdout'):
            return lcs_tests.main([engine])

    def test_failures_in_the_baseline_pass(self):
        self.assertEqual(self.main(0, output(['PASS:  a: TestA [1/1]',
                                              'FAIL:  core/network/network: TestNetwork4 [0/1]'])), 0)

    def test_a_new_failure_fails(self):
        self.assertEqual(self.main(0, output(['FAIL:  a: TestA [0/1]'])), 1)

    def test_no_summary_fails(self):
        self.assertEqual(self.main(0, output(['PASS:  a: TestA [1/1]'], None)), 1)

    def test_out_of_time_fails(self):
        self.assertEqual(self.main(None, output(['PASS:  a: TestA [1/1]'])), 1)

    def test_nothing_ran_fails(self):
        self.assertEqual(self.main(0, output([], 'All 0 tests passed')), 1)

    def test_no_engine(self):
        with mock.patch('sys.stdout'):
            self.assertEqual(lcs_tests.main(['/no/such/engine']), 2)


class RunTest(unittest.TestCase):
    """The runner prints what tput gives it as its colours, an error too:
    with no TERM, as on a CI runner, no result line could be read."""

    def env_of_run(self, environ):
        seen = {}

        def fake_run(cmd, cwd, env, timeout):
            seen.update(env)
            return 0, ''
        with mock.patch.dict(os.environ, environ, clear=True), \
                mock.patch.object(lcs_tests, 'run_timed', fake_run):
            lcs_tests.run(os.path.abspath(__file__), 10)
        return seen

    def test_the_runner_has_a_terminal_with_no_colours(self):
        for environ in ({}, {'TERM': 'xterm-256color', 'DISPLAY': ':0'}):
            env = self.env_of_run(environ)
            self.assertEqual(env.get('TERM'), 'dumb')
            self.assertNotIn('DISPLAY', env)

    def test_tput_prints_nothing_for_that_terminal(self):
        import shutil
        import subprocess
        if not shutil.which('tput'):
            self.skipTest('no tput here')
        env = dict(os.environ, TERM=lcs_tests.RUNNER_TERM)
        for args in (['colors'], ['sgr0'], ['bold'], ['setaf', '1']):
            p = subprocess.run(['tput'] + args, env=env, stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT)
            out = p.stdout.decode()
            # "colors" answers -1 or nothing; the rest print nothing
            self.assertIn(out.strip(), ('', '-1', '0'), args)


class WorkflowTest(unittest.TestCase):

    def test_build_linux_runs_them_and_they_must_pass(self):
        with open(os.path.join(ROOT, '.github', 'workflows', 'build-linux.yml'), encoding='utf-8') as f:
            text = f.read()
        step = text[text.index('- name: LiveCode Script tests\n'):]
        step = step[:step.index('\n\n')]
        # not under qemu; everywhere else a failure that neither baseline
        # has fails the build
        self.assertIn("if: matrix.arch != 'arm'", step)
        self.assertNotIn('continue-on-error', step)
        self.assertIn('python3 tools/ci/lcs_tests.py linux-${{ matrix.arch }}-bin/standalone-community'
                      ' --platform linux-${{ matrix.arch }}', step)
        # after the build, before the package that is uploaded
        self.assertLess(text.index('- name: Build\n'), text.index('- name: LiveCode Script tests\n'))

    def test_the_windows_and_mac_builds_run_them_and_the_ide_tests(self):
        for name, engine, package in (
                ('build-windows.yml', 'win-${{ matrix.arch }}-bin/standalone-community.exe',
                 'OXTB7-windows-${{ matrix.arch }}'),
                ('build-mac.yml', 'mac-bin/Standalone-Community.app/Contents/MacOS/Standalone-Community',
                 'OXTB7-mac')):
            with open(os.path.join(ROOT, '.github', 'workflows', name), encoding='utf-8') as f:
                text = f.read()
            step = text[text.index('- name: LiveCode Script tests\n'):]
            step = step[:step.index('\n\n')]
            self.assertIn('tools/ci/lcs_tests.py', step, name)
            self.assertIn(engine, ' '.join(step.split()), name)
            step = text[text.index("- name: Compile the IDE's scripts and run the IDE tests\n"):]
            step = step[:step.index('\n\n')]
            self.assertIn('tools/ci/ide_checks.py %s' % package, step, name)
            # after the package is made, before it is packed
            self.assertLess(text.index('tools/package.py'), text.index('tools/ci/ide_checks.py'), name)

    def test_the_mac_build_pictures_the_ide(self):
        with open(os.path.join(ROOT, '.github', 'workflows', 'build-mac.yml'), encoding='utf-8') as f:
            text = f.read()
        self.assertIn('tools/ci/ui_tour.py OXTB7-mac --out ide-screenshots --dark-desktop', text)
        self.assertIn('name: ide-screenshots-mac', text)


class Timed(unittest.TestCase):
    """The runner's lines are read as they come, so that a run that is
    stopped for its time still says where it was, and which tests were slow."""

    def test_what_a_program_prints_and_its_status(self):
        status, out = lcs_tests.run_timed(
            [sys.executable, '-c', 'import sys; print("one"); print("two"); sys.exit(3)'],
            ROOT, dict(os.environ), 30)
        self.assertEqual(status, 3)
        self.assertEqual(out.split(), ['one', 'two'])
        self.assertEqual([line.strip() for at, line in lcs_tests.LINE_TIMES], ['one', 'two'])

    def test_out_of_time_keeps_what_was_printed(self):
        status, out = lcs_tests.run_timed(
            [sys.executable, '-u', '-c', 'import time; print("PASS:  a: TestA [1/1]"); time.sleep(60)'],
            ROOT, dict(os.environ), 3)
        self.assertIsNone(status)
        self.assertIn('TestA', out)

    @unittest.skipUnless(os.name == 'posix', 'processes are found with pgrep')
    def test_a_test_that_holds_the_runner_is_ended_and_the_run_goes_on(self):
        # a "runner" that waits for a child that never ends, then reports
        runner = ('import subprocess, sys\n'
                  'print("PASS:  a: TestA [1/1]", flush=True)\n'
                  'code = subprocess.call([sys.executable, "-c", "import time; time.sleep(600)"])\n'
                  'print("FAIL:  a: TestHeld [0/1]", flush=True)\n'
                  'print("status", code, flush=True)\n')
        began = time.time()
        status, out = lcs_tests.run_timed([sys.executable, '-c', runner], ROOT, dict(os.environ), 120, stall=3)
        self.assertLess(time.time() - began, 60)
        self.assertEqual(status, 0)
        # the runner saw its child end by a signal and went on
        self.assertIn('FAIL:  a: TestHeld', out)
        self.assertIn('status -9', out)
        self.assertEqual(len(lcs_tests.STALLS), 1)
        self.assertIn('ended the 1 process it was waiting for', lcs_tests.STALLS[0])

    def test_main_fails_a_run_with_a_test_that_did_not_come_back(self):
        engine = os.path.abspath(__file__)
        out = io.StringIO()

        def fake(e, t):
            lcs_tests.STALLS[:] = ['after 400 s: ended the 1 process it was waiting for']
            return 0, 'PASS:  a: TestA [1/1]\nALL 1 TESTS PASSED\n', ''
        with mock.patch.object(lcs_tests, 'run', fake), mock.patch('sys.stdout', out):
            self.assertEqual(lcs_tests.main([engine]), 1)
        self.assertIn('a test did not come back; after 400 s', out.getvalue())
        lcs_tests.STALLS[:] = []

    def test_results_that_come_together_are_one_group(self):
        lines = [(1.0, 'PASS:  a: TestA [1/1]\n'), (1.5, 'noise\n'),
                 (9.0, 'FAIL:  a: TestB [0/1]\n'), (9.01, 'FAIL:  a: TestB [0/1]\n'),
                 (9.02, 'PASS:  a: TestB2 [1/1]\n'),
                 (11.0, 'PASS:  b: TestC [2/2]\n')]
        took = lcs_tests.durations(lines)
        self.assertEqual([(name, count) for seconds, name, count in took],
                         [('a: TestB', 2), ('b: TestC', 1), ('a: TestA', 1)])
        self.assertAlmostEqual(took[0][0], 8.0)
        # since the group before it began, not since its last line
        self.assertAlmostEqual(took[1][0], 2.0)

    def test_main_lists_the_slowest_and_where_a_stopped_run_was(self):
        engine = os.path.abspath(__file__)
        out = io.StringIO()

        def fake(e, t):
            lcs_tests.LINE_TIMES[:] = [(2.0, 'PASS:  a: TestA [1/1]\n'), (30.0, 'PASS:  a: TestSlow [1/1]\n')]
            return None, 'PASS:  a: TestA [1/1]\nPASS:  a: TestSlow [1/1]\n', ''
        with mock.patch.object(lcs_tests, 'run', fake), mock.patch('sys.stdout', out):
            self.assertEqual(lcs_tests.main([engine]), 1)
        text = out.getvalue()
        self.assertIn('28.0  a: TestSlow\n', text)
        self.assertIn('the last test to report was a: TestSlow', text)


class Why(unittest.TestCase):
    TAP = ('### core/files/files TestLaunch\n\nok - first\nnot ok - textEdit has been launched\n'
           '# a note\n\n### core/files/files TestLaunchWith\n\nok - other\n'
           'not ok # Subprocess exited with status 11\n')

    def test_a_failed_tests_lines_are_its_own(self):
        self.assertEqual(lcs_tests.why(self.TAP, 'core/files/files: TestLaunch'),
                         ['not ok - textEdit has been launched', '# a note'])
        self.assertEqual(lcs_tests.why(self.TAP, 'core/files/files: TestLaunchWith'),
                         ['not ok # Subprocess exited with status 11'])

    def test_a_test_not_in_the_log_has_none(self):
        self.assertEqual(lcs_tests.why(self.TAP, 'core/files/files: TestOther'), [])
        self.assertEqual(lcs_tests.why('', 'core/files/files: TestLaunch'), [])

    def test_the_log_is_the_runners(self):
        with open(os.path.join(ROOT, 'tests', 'lcs', '_testrunner.livecodescript'), encoding='utf-8') as f:
            self.assertIn('constant kLogFilename = "%s"' % lcs_tests.TAP_LOG, f.read())


class PlatformBaseline(unittest.TestCase):
    def test_a_builds_own_file_is_beside_the_baseline(self):
        path = lcs_tests.platform_baseline(lcs_tests.BASELINE, 'linux-x86')
        self.assertEqual(path, os.path.join(ROOT, 'tools', 'ci', 'lcs-tests-baseline-linux-x86.txt'))
        self.assertEqual(lcs_tests.read_baseline(path),
                         {'core/engine/localproperties: TestCenturyCutOff': False})

    def test_a_build_with_none_has_none(self):
        self.assertIsNone(lcs_tests.platform_baseline(lcs_tests.BASELINE, 'linux-x86_64'))
        self.assertIsNone(lcs_tests.platform_baseline(lcs_tests.BASELINE, None))

    def test_its_tests_are_known_with_that_platform_only(self):
        out = 'FAIL:  core/engine/localproperties: TestCenturyCutOff [1/2]\n1 OF 2 TESTS FAILED\n'
        for platform, status in (('linux-x86', 0), ('linux-arm64', 1), (None, 1)):
            argv = [os.path.abspath(__file__)] + (['--platform', platform] if platform else [])
            with mock.patch.object(lcs_tests, 'run', lambda e, t: (1, out, '')), \
                    mock.patch('sys.stdout', new_callable=io.StringIO):
                self.assertEqual(lcs_tests.main(argv), status, platform)


if __name__ == '__main__':
    unittest.main()
