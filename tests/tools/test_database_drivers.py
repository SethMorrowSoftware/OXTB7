"""Tests for the database drivers' check in tools/ci/ide_smoke.py and for
the function that PostgreSQL's driver was without on Linux and FreeBSD:
python3 -m unittest discover -s tests/tools"""

import ast
import ctypes
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..')
LIBPQ = os.path.join(ROOT, 'thirdparty', 'libpq')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))
import ide_smoke  # noqa: E402

# What the drivers of a good package answer: none of them finds a server or
# a data source, which is no problem
GOOD = ("mysql\tCan't connect to MySQL server on '127.0.0.1' (111)\n"
        "odbc\t[iODBC][Driver Manager]Data source name not found and no default driver specified. Driver could not be loaded\n"
        'postgresql\tcould not connect to server: Connection refused\n'
        'sqlite\t2\n')


class TheCheck(unittest.TestCase):

    def test_drivers_that_load_are_fine(self):
        self.assertEqual(ide_smoke.check_drivers(GOOD), [])
        self.assertEqual(ide_smoke.check_drivers(GOOD.replace('\n', '\r\n')), [])

    def test_a_driver_that_does_not_load_is_named(self):
        # 7.4.5's own answers on Linux
        report = re.sub(r'(?m)^(mysql|postgresql)\t.*$', r'\1\trevdberr,invalid database type', GOOD)
        problems = ide_smoke.check_drivers(report)
        self.assertEqual(len(problems), 2, problems)
        self.assertIn('dbmysql cannot be loaded', problems[0])
        self.assertIn('dbpostgresql cannot be loaded', problems[1])

    def test_a_driver_that_was_not_tried_is_named(self):
        problems = ide_smoke.check_drivers(GOOD.split('\n', 1)[1])
        self.assertEqual(problems, ['the smoke stack did not try the database driver dbmysql'])
        self.assertEqual(len(ide_smoke.check_drivers('')), 4)

    def test_sqlite_has_to_open_its_database(self):
        for answer in ('', 'unable to open database file', 'error 573,1,1,revOpenDatabase'):
            problems = ide_smoke.check_drivers(GOOD.replace('sqlite\t2', 'sqlite\t' + answer))
            self.assertEqual(len(problems), 1, answer)
            self.assertIn('dbsqlite', problems[0])

    def test_the_smoke_stack_tries_the_same_drivers(self):
        script = re.search(r'\non smokeDrivers\n.*?\nend smokeDrivers\n', ide_smoke.SMOKE_SCRIPT, re.S).group(0)
        tried = re.search(r'repeat for each item tType in "([^"]*)"', script).group(1)
        self.assertEqual(tuple(tried.split(',')), ide_smoke.DATABASE_DRIVERS)
        self.assertRegex(ide_smoke.SMOKE_SCRIPT, r'(?m)^  smokeDrivers$')
        # and revdb builds a driver of each name
        with open(os.path.join(ROOT, 'revdb', 'revdb.gyp'), encoding='utf-8') as f:
            built = set(re.findall(r"'target_name': 'db(\w+)',", f.read()))
        self.assertEqual(built, set(ide_smoke.DATABASE_DRIVERS))


class TheMissingFunction(unittest.TestCase):
    """PostgreSQL's client library calls crypt(), for a login of servers
    before 8.4. On Linux and FreeBSD that function is in a library of its
    own, which the driver did not name, so it could not be loaded."""

    def test_libpq_has_its_own_where_the_system_keeps_it_apart(self):
        with open(os.path.join(LIBPQ, 'libpq.gyp'), encoding='utf-8') as f:
            built = ast.literal_eval(f.read())['targets'][0]['conditions'][0][1]
        self.assertIn('src/crypt.c', built['sources'])
        self.assertNotIn(['include', '^src/crypt\\.c$'], built['sources/'])
        where = [c[0] for c in built['conditions'] if ['include', '^src/crypt\\.c$'] in c[1].get('sources/', [])]
        self.assertEqual(where, ['OS == "linux" or OS == "freebsd"'])

    @unittest.skipUnless(sys.platform.startswith('linux') and shutil.which('cc'), 'needs a C compiler on Linux')
    def test_it_answers_as_the_system_does(self):
        with tempfile.TemporaryDirectory() as work:
            library = os.path.join(work, 'crypt.so')
            subprocess.run(['cc', '-shared', '-fPIC', '-O2', '-w', '-DHAVE_CONFIG_H',
                            '-I' + os.path.join(LIBPQ, 'include'), '-I' + os.path.join(LIBPQ, 'src'),
                            os.path.join(LIBPQ, 'src', 'crypt.c'), '-o', library], check=True)
            crypt = ctypes.CDLL(library).crypt
            crypt.restype, crypt.argtypes = ctypes.c_char_p, [ctypes.c_char_p, ctypes.c_char_p]
            # (made with glibc's crypt())
            for password, salt, answer in ((b'rasmuslerdorf', b'rl', b'rl.3StKT.4T8M'),
                                           (b'postgres', b'ab', b'abIcHwP9o83VI'),
                                           (b'', b'..', b'..X8NBuQ4l6uQ'),
                                           (b'K\xe4se', b'z9', b'z93tt8fDjCF.c')):
                self.assertEqual(crypt(password, salt), answer)


if __name__ == '__main__':
    unittest.main()
