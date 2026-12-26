"""tools/ci/mysql_checks.py, which runs the MySQL driver's tests
(tests/lcs/core/database/mysql-driver.livecodescript) against real servers
in CI: what counts as a problem, that a server is always removed, and that
build-linux.yml runs it. The servers themselves are CI's.

    python3 -m unittest discover -s tests/tools"""

import contextlib
import io
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import mysql_checks  # noqa: E402


class ProblemsTest(unittest.TestCase):

    def test_a_test_that_passed_has_none(self):
        self.assertEqual(mysql_checks.problems(0, 'ok - connects (1)\nok - SELECT 1 gives (1)\n# a note\n'), [])

    def test_a_check_that_failed(self):
        self.assertEqual(mysql_checks.problems(0, 'ok - connects (1)\nnot ok - the timeout (9 ms)\n'),
                         ['not ok - the timeout (9 ms)'])

    def test_a_skipped_check_is_one(self):
        # the server is there: the driver is not beside the engine, say
        said = 'ok - types # SKIP no revdb and MySQL driver beside this engine'
        self.assertEqual(mysql_checks.problems(0, said + '\n'), [said])

    def test_an_engine_that_stopped(self):
        self.assertEqual(mysql_checks.problems(1, 'ok - a\nERROR: 465,12,3\n'),
                         ['the engine stopped with status 1', 'ERROR: 465,12,3'])
        self.assertEqual(mysql_checks.problems(-11, 'ok - a\n'), ['the engine stopped with status -11'])
        self.assertEqual(mysql_checks.problems(None, 'ok - a\n'), ['the engine stopped with no answer'])

    def test_a_test_that_checked_nothing(self):
        self.assertEqual(mysql_checks.problems(0, ''), ['it checked nothing'])


class TestsTest(unittest.TestCase):

    def test_the_tests_are_the_scripts(self):
        names = mysql_checks.tests()
        self.assertIn('TestAServerThatSaysNothing', names)
        self.assertIn('TestTLS', names)
        self.assertGreater(len(names), 8)
        self.assertEqual(len(names), len(set(names)))


class ServersTest(unittest.TestCase):

    def setUp(self):
        self.engine = tempfile.NamedTemporaryFile()
        self.addCleanup(self.engine.close)
        self.calls = []

    def main(self, *args, run, docker=None):
        def fake(*a, timeout=60):
            self.calls.append(a)
            if docker:
                answer = docker(a)
                if answer:
                    return answer
            return 0, {'run': 'the-id', 'port': '127.0.0.1:49153'}.get(a[0], '')
        said = io.StringIO()
        with mock.patch.object(mysql_checks, 'docker', fake), mock.patch.object(mysql_checks, 'run', run), \
                mock.patch.object(mysql_checks.time, 'sleep', lambda s: None), contextlib.redirect_stdout(said):
            code = mysql_checks.main([self.engine.name, *args])
        return code, said.getvalue()

    def removed(self):
        return [a for a in self.calls if a[0] == 'rm']

    def test_each_image_gets_a_server_and_all_are_removed(self):
        hosts = []

        def run(engine, server, name):
            hosts.append(server.host)
            return 0, 'ok - fine\n'
        code, said = self.main(run=run)
        self.assertEqual(code, 0, said)
        self.assertEqual(len([a for a in self.calls if a[0] == 'run']), len(mysql_checks.IMAGES))
        self.assertEqual(len(self.removed()), len(mysql_checks.IMAGES))
        self.assertEqual(set(hosts), {'127.0.0.1:49153'})
        for image in mysql_checks.IMAGES:
            self.assertIn('%s: %d of' % (image, len(mysql_checks.tests())), said)

    def test_one_failure_fails_the_check(self):
        code, said = self.main('--image', 'mysql:8.4',
                               run=lambda e, s, name: (0, ('not ok' if name == 'TestTLS' else 'ok') + ' - it\n'))
        self.assertEqual(code, 1)
        self.assertIn('FAIL  TestTLS', said)
        self.assertEqual(len(self.removed()), 1)

    def test_a_server_that_does_not_start_fails_the_check(self):
        with mock.patch.object(mysql_checks, 'START', -1):
            code, said = self.main('--image', 'mariadb:11.4', run=None,
                                   docker=lambda a: (1, 'no') if a[0] == 'exec' else None)
        self.assertEqual(code, 1)
        self.assertIn('mariadb:11.4 did not start', said)
        self.assertEqual(len(self.removed()), 1)

    def test_an_image_that_cannot_be_fetched_is_tried_three_times(self):
        code, said = self.main('--image', 'mysql:8.0', run=None, docker=lambda a: (1, 'away') if a[0] == 'pull' else None)
        self.assertEqual(code, 1)
        self.assertIn('could not fetch mysql:8.0: away', said)
        self.assertEqual(len([a for a in self.calls if a[0] == 'pull']), 3)

    def test_a_server_that_is_running_is_left_alone(self):
        code, said = self.main('--server', '10.0.0.1:3306', run=lambda e, s, n: (0, 'ok - it\n'))
        self.assertEqual((code, self.calls), (0, []), said)


class WorkflowTest(unittest.TestCase):

    def test_the_linux_build_runs_it(self):
        with open(os.path.join(ROOT, '.github', 'workflows', 'build-linux.yml'), encoding='utf-8') as f:
            self.assertIn('python3 tools/ci/mysql_checks.py linux-x86_64-bin/standalone-community', f.read())


if __name__ == '__main__':
    unittest.main()
