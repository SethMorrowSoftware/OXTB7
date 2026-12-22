"""tools/ci/asan_tests.py, the --asan option of tools/build-linux.sh and
.github/workflows/asan.yml.

    python3 -m unittest discover -s tests/tools"""

import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import asan_tests  # noqa: E402

# a report as gcc 13's AddressSanitizer writes it (the read past the needle
# of MCUnicodeFirstIndexOf that the first run found)
OVERFLOW = '''=================================================================
==8084==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x5020000728b0 at pc 0x000000d28757 bp 0x7fff04eaec90 sp 0x7fff04eaec80
READ of size 4 at 0x5020000728b0 thread T0
    #0 0xd28756 in MCUnicodeFirstIndexOf(void const*, unsigned int, bool, void const*, unsigned int, bool, MCUnicodeCompareOption, unsigned int&) ../../libfoundation/src/foundation-unicode.cpp:974
    #1 0xd063e3 in MCStringFirstIndexOf(__MCString*, __MCString*, unsigned int, unsigned int, unsigned int&) ../../libfoundation/src/foundation-string.cpp:2903
0x5020000728b2 is located 0 bytes after 2-byte region [0x5020000728b0,0x5020000728b2)
'''

# one whose first frames are the sanitizer's interceptor and a C header
OVERLAP = '''=================================================================
==17037==ERROR: AddressSanitizer: strcpy-param-overlap: memory ranges [0x502000100214,0x502000100219) and [0x502000100215, 0x50200010021a) overlap
    #0 0x7fe4db4a799c in strcpy ../../../../src/libsanitizer/asan/asan_interceptors.cpp:561
    #1 0xa1190c in strcpy /usr/include/x86_64-linux-gnu/bits/string_fortified.h:79
    #2 0xa1190c in MCUIDC::lookupcolor(__MCString*, MCColor*) ../../engine/src/uidc.cpp:1628
    #3 0xa12b26 in MCUIDC::parsecolor(__MCString*, MCColor&, __MCString**) ../../engine/src/uidc.cpp:1736
'''

# one inside a library with no source lines
NO_SOURCE = '''==24973==ERROR: AddressSanitizer: global-buffer-overflow on address 0x55a0f4a483e4
READ of size 8 at 0x55a0f4a483e4 thread T0
    #0 0x55a0f2a1c1f3 in ctr_BCC_update (/home/x/server-community+0x17bf1f3) (BuildId: 137a)
'''


class SummaryTest(unittest.TestCase):

    def test_the_fault_and_the_first_frame(self):
        self.assertEqual(
            asan_tests.summarize(OVERFLOW),
            'heap-buffer-overflow in MCUnicodeFirstIndexOf(void const*, unsigned int, bool, '
            'void const*, unsigned int, bool, MCUnicodeCompareOption, unsigned int&) '
            '(libfoundation/src/foundation-unicode.cpp:974)')

    def test_the_first_frame_of_the_engines_own_code(self):
        self.assertEqual(asan_tests.summarize(OVERLAP),
                         'strcpy-param-overlap in MCUIDC::lookupcolor(__MCString*, MCColor*) '
                         '(engine/src/uidc.cpp:1628)')

    def test_a_report_with_no_source_line_is_still_a_report(self):
        self.assertEqual(asan_tests.summarize(NO_SOURCE), 'global-buffer-overflow')
        self.assertEqual(asan_tests.summarize('something else'), 'report')


class ReportsTest(unittest.TestCase):

    def test_every_report_of_the_folder_is_found(self):
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(asan_tests.reports(folder), [])
            for name, text in (('asan.101', OVERFLOW), ('asan.102', OVERLAP), ('other.txt', 'x')):
                with open(os.path.join(folder, name), 'w', encoding='utf-8') as f:
                    f.write(text)
            found = asan_tests.reports(folder)
            self.assertEqual(sorted(n for n, s in found), ['asan.101', 'asan.102'])
            self.assertTrue(all(s for n, s in found))

    def test_no_engine_is_an_error_not_a_pass(self):
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(asan_tests.main([folder]), 2)

    def test_a_stop_by_the_sanitizer_has_a_status_of_its_own_and_leaks_are_off(self):
        self.assertIn('exitcode=86', asan_tests.OPTIONS)
        self.assertIn('detect_leaks=0', asan_tests.OPTIONS)
        self.assertIn('log_path=%s', asan_tests.OPTIONS)


class BuildAndWorkflowTest(unittest.TestCase):

    def read(self, *parts):
        with open(os.path.join(ROOT, *parts), encoding='utf-8') as f:
            return f.read()

    def test_the_build_script_builds_beside_the_ordinary_build(self):
        text = self.read('tools', 'build-linux.sh')
        self.assertIn('--asan) ASAN=1; shift ;;', text)
        self.assertIn('builddir_name=out-asan', text)
        self.assertIn('-fsanitize=address', text)
        self.assertIn('TARGETS=(standalone-community server-community)', text)

    def test_the_workflow_builds_with_it_and_fails_on_a_report(self):
        text = self.read('.github', 'workflows', 'asan.yml')
        self.assertIn('tools/build-linux.sh --arch x86_64 --asan', text)
        self.assertIn('python3 tools/ci/asan_tests.py build-linux-x86_64/livecode/out-asan/Release', text)
        self.assertIn('pull_request:', text)
        self.assertIn('permissions:\n  contents: read', text)
        self.assertNotIn('continue-on-error', text)
        self.assertIn('persist-credentials: false', text)


if __name__ == '__main__':
    unittest.main()
