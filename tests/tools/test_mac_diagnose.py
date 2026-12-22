"""tools/ci/mac_diagnose.py: macOS's crash reports and samples, for a log"""

import io
import json
import os
import sys
import tempfile
import time
import unittest
from unittest import mock

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import mac_diagnose  # noqa: E402

HEADER = {'app_name': 'oxtb7', 'app_version': '7.4.5', 'bug_type': '309'}
REPORT = {
    'procName': 'oxtb7',
    'exception': {'type': 'EXC_BAD_ACCESS', 'signal': 'SIGSEGV', 'subtype': 'KERN_INVALID_ADDRESS at 0x10'},
    'termination': {'indicator': 'Segmentation fault: 11'},
    'faultingThread': 1,
    'usedImages': [{'name': 'oxtb7'}, {'name': 'AppKit'}],
    'threads': [
        {'frames': [{'imageIndex': 1, 'imageOffset': 64, 'symbol': 'other', 'symbolLocation': 4}]},
        {'triggered': True, 'queue': 'com.apple.main-thread', 'frames': [
            {'imageIndex': 0, 'imageOffset': 4096, 'symbol': 'MCField::draw', 'symbolLocation': 120,
             'sourceFile': 'field.cpp', 'sourceLine': 2700},
            {'imageIndex': 1, 'imageOffset': 255},
            {'imageIndex': 9, 'imageOffset': 16, 'symbol': 'start', 'symbolLocation': 0}]},
    ],
}


def ips(header=HEADER, report=REPORT):
    return json.dumps(header) + '\n' + json.dumps(report, indent=1)


class Ips(unittest.TestCase):

    def test_what_ended_it_and_the_crashed_threads_stack(self):
        header, report = mac_diagnose.read_ips(ips())
        lines = mac_diagnose.describe_ips(header, report)
        self.assertEqual(lines[0], 'oxtb7 7.4.5: EXC_BAD_ACCESS SIGSEGV (KERN_INVALID_ADDRESS at 0x10)')
        self.assertEqual(lines[1], '  ended by: Segmentation fault: 11')
        self.assertEqual(lines[2], '  the thread that crashed (com.apple.main-thread):')
        self.assertEqual(lines[3], '    0  oxtb7  MCField::draw + 120 (field.cpp:2700)')
        # no symbol: the image and the offset in it
        self.assertEqual(lines[4], '    1  AppKit  0xff')
        # an image the report does not list
        self.assertEqual(lines[5], '    2  ?  start + 0')
        # the other thread is not printed
        self.assertNotIn('other', '\n'.join(lines))

    def test_the_faulting_thread_when_none_is_marked(self):
        report = json.loads(json.dumps(REPORT))
        del report['threads'][1]['triggered']
        lines = mac_diagnose.describe_ips(HEADER, report)
        self.assertIn('MCField::draw', '\n'.join(lines))

    def test_only_so_many_frames(self):
        report = json.loads(json.dumps(REPORT))
        report['threads'][1]['frames'] = [{'imageIndex': 0, 'imageOffset': n} for n in range(200)]
        lines = mac_diagnose.describe_ips(HEADER, report, frames=10)
        self.assertEqual(len([l for l in lines if l.startswith('   ')]), 10)

    def test_what_is_not_json_reads_as_nothing(self):
        self.assertEqual(mac_diagnose.read_ips('Process: oxtb7\nmore'), ({}, {}))
        self.assertEqual(mac_diagnose.read_ips(json.dumps(HEADER) + '\nnot json'), (HEADER, {}))


class CrashText(unittest.TestCase):
    TEXT = ('Process:               oxtb7 [123]\nVersion:               7.4.5\nOther: x\n\n'
            'Exception Type:        EXC_BAD_ACCESS (SIGSEGV)\nCrashed Thread:        0\n\n'
            'Thread 0 Crashed:: Dispatch queue: com.apple.main-thread\n'
            '0   oxtb7   0x0001 MCStack::open() + 12\n1   AppKit  0x0002 -[NSApp run] + 4\n\n'
            'Thread 1:\n0   libsystem   0x0003 wait + 1\n')

    def test_its_head_and_the_crashed_thread(self):
        lines = mac_diagnose.describe_crash_text(self.TEXT)
        self.assertEqual(lines[0], 'Process:               oxtb7 [123]')
        self.assertIn('Exception Type:        EXC_BAD_ACCESS (SIGSEGV)', lines)
        self.assertNotIn('Other: x', lines)
        self.assertEqual(lines[-2:], ['  0   oxtb7   0x0001 MCStack::open() + 12',
                                      '  1   AppKit  0x0002 -[NSApp run] + 4'])


class Reports(unittest.TestCase):

    def test_the_recent_ones_of_the_engines(self):
        with tempfile.TemporaryDirectory() as d:
            now = time.time()
            for name, age in (('oxtb7-2026-12-22-101010.ips', 60), ('Standalone-Community_old.crash', 9000),
                              ('Finder-2026.ips', 60), ('Standalone-Community-new.ips', 30)):
                path = os.path.join(d, name)
                with open(path, 'w') as f:
                    f.write(ips())
                os.utime(path, (now - age, now - age))
            got = mac_diagnose.recent_reports(d, 120, mac_diagnose.ENGINES, now)
            # oldest first; not another program's, not one from before
            self.assertEqual([os.path.basename(p) for p in got],
                             ['oxtb7-2026-12-22-101010.ips', 'Standalone-Community-new.ips'])
            out = io.StringIO()
            with mock.patch('sys.stdout', out):
                self.assertEqual(mac_diagnose.crashes(120, mac_diagnose.ENGINES, d), 2)
            self.assertIn('--- oxtb7-2026-12-22-101010.ips', out.getvalue())
            self.assertIn('MCField::draw + 120', out.getvalue())

    def test_none_says_so(self):
        with tempfile.TemporaryDirectory() as d:
            out = io.StringIO()
            with mock.patch('sys.stdout', out):
                self.assertEqual(mac_diagnose.crashes(120, ('oxtb7',), d), 0)
            self.assertIn('no crash report of oxtb7 in the last 120 minutes', out.getvalue())


class Sample(unittest.TestCase):
    TEXT = ('Analysis of sampling oxtb7 (pid 5)\n\nCall graph:\n    812 Thread_1   DispatchQueue_1: com.apple.main-thread\n'
            '      812 MCScreenDC::wait  (in oxtb7) + 400\n\nTotal number in stack (recursive counted multiple)\n'
            '        5 x\n\nBinary Images:\n   0x1 oxtb7\n')

    def test_the_call_graph_alone(self):
        self.assertEqual(mac_diagnose.call_graph(self.TEXT),
                         ['Call graph:', '    812 Thread_1   DispatchQueue_1: com.apple.main-thread',
                          '      812 MCScreenDC::wait  (in oxtb7) + 400'])

    def test_all_of_what_has_none(self):
        self.assertEqual(mac_diagnose.call_graph('sample cannot find the process\n\n'),
                         ['sample cannot find the process'])

    def test_nothing_is_run_elsewhere(self):
        with mock.patch.object(mac_diagnose.sys, 'platform', 'linux'), \
                mock.patch.object(mac_diagnose.subprocess, 'run', side_effect=AssertionError('ran')):
            self.assertEqual(mac_diagnose.sample('oxtb7'), 0)
            with mock.patch('sys.stdout', io.StringIO()):
                self.assertEqual(mac_diagnose.main(['crashes']), 0)


if __name__ == '__main__':
    unittest.main()
