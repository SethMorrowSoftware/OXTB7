"""tools/ci/server_cgi_check.py and its table, tests/smoke/cgi/requests.txt.

    python3 -m unittest discover -s tests/tools"""

import os
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import server_cgi_check  # noqa: E402


class RequestsTest(unittest.TestCase):

    def setUp(self):
        self.requests = server_cgi_check.read_requests()

    def test_the_table_reads_and_has_no_request_twice(self):
        self.assertGreater(len(self.requests), 30)
        keys = [(q, c) for q, c, a in self.requests]
        self.assertEqual(len(keys), len(set(keys)))

    def test_the_requests_that_crashed_are_in_it_with_an_answer(self):
        answers = dict(((q, c), a) for q, c, a in self.requests)
        self.assertEqual(answers[('a=ab%zzz', '')], 'a%3Dabz%3B')
        self.assertEqual(answers[('a=abc%zz%0D%0A', '')], 'a%3Dabc%0D%0D%0A%3B')
        self.assertEqual(answers[('', 'c=ab%zzz; d=1')], 'C%3Ac%3Dabz%3BC%3Ad%3D1%3B')

    def test_what_a_request_decodes_to_is_kept_oddities_and_all(self):
        # an encoded CR LF mostly keeps its CR, as it always did; server
        # scripts may rely on it
        answers = dict(((q, c), a) for q, c, a in self.requests)
        self.assertEqual(answers[('a=x%0D%0Ay', '')], 'a%3Dx%0D%0D%0Ay%3B')
        self.assertEqual(answers[('a=%0D%0A', '')], 'a%3D%0D%0A%3B')
        self.assertEqual(answers[('a=hello+world', '')], 'a%3Dhello+world%3B')

    def test_a_cookie_that_ends_in_a_space_is_asked_for(self):
        self.assertIn(('', 'c=1; '), [(q, c) for q, c, a in self.requests])


class AnswerTest(unittest.TestCase):

    def test_the_answer_is_the_line_after_the_headers(self):
        out = b'Content-Type: text/html; charset=iso-8859-1\r\n\r\nANSWER:a%3Db%3B'
        self.assertEqual(server_cgi_check.answer_of(out), 'a%3Db%3B')

    def test_an_empty_answer_is_an_answer_and_none_is_not(self):
        self.assertEqual(server_cgi_check.answer_of(b'Content-Type: text/html\n\nANSWER:'), '')
        self.assertIsNone(server_cgi_check.answer_of(b'Content-Type: text/html\n\n'))
        self.assertIsNone(server_cgi_check.answer_of(b''))

    def test_the_environment_is_the_requests_alone(self):
        env = server_cgi_check.environment('a=b', 'c=1')
        self.assertEqual(env['QUERY_STRING'], 'a=b')
        self.assertEqual(env['HTTP_COOKIE'], 'c=1')
        self.assertEqual(env['GATEWAY_INTERFACE'], 'CGI/1.1')
        self.assertTrue(env['PATH_TRANSLATED'].endswith('tests/smoke/cgi/page.lc'))
        self.assertTrue(os.path.isfile(server_cgi_check.PAGE))
        for name in env:
            self.assertIn(name, server_cgi_check.KEEP + (
                'GATEWAY_INTERFACE', 'SERVER_PROTOCOL', 'REQUEST_METHOD', 'QUERY_STRING',
                'HTTP_COOKIE', 'PATH_TRANSLATED'))


class WiringTest(unittest.TestCase):

    def test_every_builds_server_test_and_the_sanitizer_run_send_the_requests(self):
        for name in ('check_build_output.py', 'asan_tests.py'):
            with open(os.path.join(ROOT, 'tools', 'ci', name), encoding='utf-8') as f:
                self.assertIn('server_cgi_check.check(', f.read(), name)

    def test_the_freebsd_and_haiku_machines_are_given_the_check(self):
        # they run check_build_output.py from a copy of the files named in
        # REPO_FILES: without this one Haiku's server test stopped on the
        # import
        sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))
        import freebsd_vm
        import haiku_vm
        for vm in (freebsd_vm, haiku_vm):
            self.assertIn('tools/ci/server_cgi_check.py', vm.REPO_FILES, vm.__name__)
            self.assertIn('tests/smoke', vm.REPO_FILES, vm.__name__)

    def test_everything_check_build_output_imports_from_its_folder_is_given_too(self):
        import re
        import freebsd_vm
        import haiku_vm
        with open(os.path.join(ROOT, 'tools', 'ci', 'check_build_output.py'), encoding='utf-8') as f:
            text = f.read()
        for name in re.findall(r'^\s*import (\w+)\s*$', text, re.M):
            if os.path.isfile(os.path.join(ROOT, 'tools', 'ci', name + '.py')):
                for vm in (freebsd_vm, haiku_vm):
                    self.assertIn('tools/ci/%s.py' % name, vm.REPO_FILES, vm.__name__)

    def test_check_build_output_runs_there_with_no_other_file_of_the_tools(self):
        # an import from tools/ itself, for the ARMv6 build alone, stopped
        # both machines' server tests
        import check_build_output
        import freebsd_vm
        import haiku_vm
        for vm, folder in ((freebsd_vm, 'freebsd-x86_64-bin'), (haiku_vm, 'haiku-x86_64-bin')):
            with tempfile.TemporaryDirectory() as tmp:
                given = [rel for rel in vm.REPO_FILES if rel.endswith('.py')]
                made = [os.path.join(folder, f) for f in check_build_output.expected_files(folder)]
                for rel in given + made:
                    path = os.path.join(tmp, rel)
                    os.makedirs(os.path.dirname(path), exist_ok=True)
                    if rel in given:
                        shutil.copyfile(os.path.join(ROOT, rel), path)
                    else:
                        open(path, 'w').close()
                r = subprocess.run([sys.executable, 'tools/ci/check_build_output.py', folder], cwd=tmp,
                                   capture_output=True, text=True)
                self.assertEqual((r.returncode, r.stderr), (0, ''), vm.__name__)


if __name__ == '__main__':
    unittest.main()
