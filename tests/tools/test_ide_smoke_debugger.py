"""tools/ci/ide_smoke.py on Windows starts the IDE under the SDK's console
debugger, so that a crash or a stop on a machine nobody sits at leaves its
stacks in the log."""

import os
import sys
import unittest
from unittest import mock

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import ide_smoke  # noqa: E402


class FindCdb(unittest.TestCase):

    def test_only_on_windows(self):
        with mock.patch.object(ide_smoke.sys, 'platform', 'linux'):
            self.assertIsNone(ide_smoke.find_cdb('/x/oxtb7', isfile=lambda p: True))

    def test_the_debugger_of_the_engines_architecture(self):
        with mock.patch.object(ide_smoke.sys, 'platform', 'win32'), \
                mock.patch.dict(os.environ, {}, clear=False):
            os.environ.pop('OXTB7_SMOKE_CDB', None)
            got = ide_smoke.find_cdb(r'D:\a\OXTB7-windows-x86\oxtb7.exe', isfile=lambda p: True)
            self.assertIn(r'Debuggers\x86\cdb.exe', got)
            got = ide_smoke.find_cdb(r'D:\a\OXTB7-windows-x64\oxtb7.exe', isfile=lambda p: True)
            self.assertIn(r'Debuggers\x64\cdb.exe', got)
            # x86_64 and x86-64 are the 64-bit one
            got = ide_smoke.find_cdb(r'D:\a\Windows\x86-64\oxtb7.exe', isfile=lambda p: True)
            self.assertIn(r'Debuggers\x64\cdb.exe', got)

    def test_none_without_the_sdk_or_when_turned_off(self):
        with mock.patch.object(ide_smoke.sys, 'platform', 'win32'):
            self.assertIsNone(ide_smoke.find_cdb(r'D:\x64\oxtb7.exe', isfile=lambda p: False))
            with mock.patch.dict(os.environ, {'OXTB7_SMOKE_CDB': '0'}):
                self.assertIsNone(ide_smoke.find_cdb(r'D:\x64\oxtb7.exe', isfile=lambda p: True))


class Command(unittest.TestCase):

    def test_it_runs_without_a_stop_and_reports_at_the_first(self):
        cmd = ide_smoke.cdb_command('cdb.exe', os.path.join(ROOT, 'bin', 'oxtb7.exe'), 'smoke.livecode')
        self.assertEqual(cmd[0], 'cdb.exe')
        # no stop at the start or the end, so a start with no crash is a start
        self.assertIn('-g', cmd)
        self.assertIn('-G', cmd)
        self.assertEqual(cmd[-2:], [os.path.join(ROOT, 'bin', 'oxtb7.exe'), 'smoke.livecode'])
        on_stop = cmd[cmd.index('-c') + 1]
        self.assertTrue(on_stop.startswith('.echo ' + ide_smoke.CDB_MARK))
        # it must quit, or the debugger waits for someone to type
        self.assertTrue(on_stop.rstrip().endswith('; q'))
        self.assertTrue(ide_smoke.CDB_ON_HANG.rstrip().endswith('; qd'))
        # no symbol server: a start must not wait for the network
        self.assertNotIn('srv*', cmd[cmd.index('-y') + 1].lower())
        self.assertIn(os.path.join(ROOT, 'bin'), cmd[cmd.index('-y') + 1])


class Report(unittest.TestCase):

    def test_what_the_debugger_said_at_its_stop(self):
        log = 'ModLoad: 0001 kernel32.dll\nhello\n%s\nAccess violation\n00 engine!MCStack::open\n' % ide_smoke.CDB_MARK
        self.assertEqual(ide_smoke.debugger_report(log),
                         ide_smoke.CDB_MARK + '\nAccess violation\n00 engine!MCStack::open')

    def test_a_run_with_no_stop_has_none(self):
        self.assertEqual(ide_smoke.debugger_report('ModLoad: 0001 kernel32.dll\nhello\n'), '')

    def test_a_crash_is_called_one(self):
        self.assertEqual(ide_smoke.describe_end('crash', ['about: open']), 'exit crash, last step: about: open')


if __name__ == '__main__':
    unittest.main()
