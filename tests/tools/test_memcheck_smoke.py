"""tools/ci/memcheck_smoke.py, which runs the smoke scripts under
Valgrind's memcheck, and its step in .github/workflows/build-linux.yml.

    python3 -m unittest discover -s tests/tools"""

import contextlib
import io
import os
import shutil
import stat
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import memcheck_smoke  # noqa: E402

# a report as memcheck writes it (the size of a picture cut short in its
# header, which the first run found)
UNINITIALISED = '''==4242== Conditional jump or move depends on uninitialised value(s)
==4242==    at 0x29797D: MCImage::openimage() (ifile.cpp:194)
==4242==    by 0x33B859: MCImage::GetImageData(MCExecContext&, __MCData*&) (exec-interface-image.cpp:434)
==4242==  Uninitialised value was created by a heap allocation
==4242==    at 0x4846FA3: operator new(unsigned long) (in /usr/libexec/valgrind/vgpreload_memcheck-amd64-linux.so)
==4242==    by 0x2A22D0: MCImageRepGetResident(void*, unsigned int, MCImageRep*&) (image_rep.cpp:530)
==4242== 
==4242== Invalid read of size 4
==4242==    at 0x55EF6C: MCNativeCharsFormatV (foundation-nativechars.cpp:32)
==4242==  Address 0x76a8710 is 0 bytes after a block of size 16 alloc'd
==4242== 
==4242== Conditional jump or move depends on uninitialised value(s)
==4242==    at 0x465C5E: MCImage::resetimage() (iutil.cpp:1084)
'''

# A stand-in for valgrind, called as the check calls it (options, then
# --log-file=LOG, the engine and the script): it writes what the script's
# first line asks for
FAKE_VALGRIND = '''#!/bin/sh
for a in "$@"; do
  case "$a" in --log-file=*) log="${a#--log-file=}" ;; esac
  script="$a"
done
: > "$log"
case "$(head -n 1 "$script")" in
  report) cat "$REPORT" > "$log"; echo "one"; exit 97 ;;
  quiet-report) cat "$REPORT" > "$log"; echo "one"; exit 0 ;;
  short) exit 0 ;;
  fails) echo "one"; exit 3 ;;
  folder) echo "$OXTB7_SMOKE_DIR"; exit 0 ;;
esac
echo "one"
exit 0
'''

POSIX = os.name == 'posix'


class Reports(unittest.TestCase):
    def test_each_report_is_found_by_its_first_line(self):
        self.assertEqual(memcheck_smoke.reports(UNINITIALISED),
                         ['Conditional jump or move depends on uninitialised value(s)',
                          'Invalid read of size 4',
                          'Conditional jump or move depends on uninitialised value(s)'])

    def test_a_log_with_no_report_has_none(self):
        self.assertEqual(memcheck_smoke.reports(''), [])
        self.assertEqual(memcheck_smoke.reports('==1== \n'), [])

    def test_output_is_compared_whatever_its_line_ends(self):
        self.assertTrue(memcheck_smoke.same('a\r\nb\r\n\r\n', 'a\nb\n'))
        self.assertFalse(memcheck_smoke.same('a\n', 'a\nb\n'))

    def test_mismatched_frees_and_leaks_are_left_out_and_a_report_has_a_status_of_its_own(self):
        self.assertIn('--show-mismatched-frees=no', memcheck_smoke.OPTIONS)
        self.assertIn('--leak-check=no', memcheck_smoke.OPTIONS)
        self.assertIn('--error-exitcode=%d' % memcheck_smoke.STATUS, memcheck_smoke.OPTIONS)
        # (the engine's operator new and delete are malloc and free)
        with open(os.path.join(ROOT, 'engine', 'src', 'util.cpp')) as f:
            text = f.read()
        self.assertRegex(text, r'void \*operator new\[\] \(size_t size\)\s*\{\s*return malloc\(size\);')
        self.assertRegex(text, r'void operator delete \(void \*p\)\s*\{\s*free\(p\);')


@unittest.skipUnless(POSIX, 'memcheck runs the Linux engine')
class Check(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.work)
        self.smoke = os.path.join(self.work, 'smoke')
        os.makedirs(self.smoke)
        self.valgrind = os.path.join(self.work, 'valgrind')
        with open(self.valgrind, 'w') as f:
            f.write(FAKE_VALGRIND)
        os.chmod(self.valgrind, os.stat(self.valgrind).st_mode | stat.S_IEXEC)
        self.engine = os.path.join(self.work, 'server-community')
        shutil.copy(self.valgrind, self.engine)
        report = os.path.join(self.work, 'report.txt')
        with open(report, 'w') as f:
            f.write(UNINITIALISED)
        os.environ['REPORT'] = report
        self.addCleanup(os.environ.pop, 'REPORT', None)
        self.reports = os.path.join(self.work, 'reports')

    def script(self, name, first_line, expected='one\n'):
        with open(os.path.join(self.smoke, name + '.lc'), 'w') as f:
            f.write(first_line + '\n')
        with open(os.path.join(self.smoke, name + '.expected'), 'w') as f:
            f.write(expected)

    def main(self):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            status = memcheck_smoke.main([self.engine, '--reports', self.reports, '--valgrind', self.valgrind,
                                          '--smoke', self.smoke])
        return status, out.getvalue(), err.getvalue()

    def test_scripts_with_no_report_pass_and_leave_no_log(self):
        self.script('a', 'fine')
        self.script('b', 'fine')
        status, out, _ = self.main()
        self.assertEqual(status, 0, out)
        self.assertEqual(out, 'a: no report\nb: no report\n')
        self.assertEqual(os.listdir(self.reports), [])

    def test_a_report_fails_and_its_log_is_kept(self):
        self.script('a', 'fine')
        self.script('damaged', 'report')
        status, out, _ = self.main()
        self.assertEqual(status, 1, out)
        self.assertIn('damaged: 3 memcheck reports\n', out)
        self.assertIn('    2 x Conditional jump or move depends on uninitialised value(s)\n', out)
        self.assertIn('    1 x Invalid read of size 4\n', out)
        self.assertIn('::error::memcheck: damaged: 3 memcheck reports\n', out)
        self.assertEqual(os.listdir(self.reports), ['damaged.memcheck.txt'])

    def test_a_report_fails_whatever_the_exit_status(self):
        self.script('damaged', 'quiet-report')
        status, out, _ = self.main()
        self.assertEqual(status, 1, out)
        self.assertIn('damaged: 3 memcheck reports', out)

    def test_a_script_that_stops_early_does_not_pass(self):
        self.script('a', 'short')
        self.script('b', 'fails')
        status, out, _ = self.main()
        self.assertEqual(status, 1, out)
        self.assertIn('a: no report, but it did not print its .expected\n', out)
        self.assertIn('b: exit status 3\n', out)

    def test_a_script_is_given_the_folder_of_its_input_files(self):
        self.script('a', 'folder', self.smoke.replace(os.sep, '/') + '\n')
        status, out, _ = self.main()
        self.assertEqual(status, 0, out)

    def test_no_engine_valgrind_or_scripts_cannot_run(self):
        status, _, err = self.main()
        self.assertEqual(status, 2)
        self.assertIn('no scripts in', err)
        self.script('a', 'fine')
        os.remove(self.valgrind)
        status, _, err = self.main()
        self.assertEqual(status, 2)
        self.assertIn('valgrind is not installed', err)
        os.remove(self.engine)
        status, _, err = self.main()
        self.assertEqual(status, 2)
        self.assertIn('no server engine at', err)


class Workflow(unittest.TestCase):
    def test_the_linux_x86_64_build_runs_it(self):
        with open(os.path.join(ROOT, '.github', 'workflows', 'build-linux.yml')) as f:
            text = f.read()
        self.assertIn("        if: matrix.arch == 'x86_64'\n", text)
        self.assertIn('python3 tools/ci/memcheck_smoke.py linux-x86_64-bin/server-community', text)
        self.assertIn('valgrind', text.split('python3 tools/ci/memcheck_smoke.py')[0].split('- name:')[-1])


if __name__ == '__main__':
    unittest.main()
