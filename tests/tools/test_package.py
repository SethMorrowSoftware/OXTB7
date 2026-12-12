"""Tests for tools/package.py and tools/ci/ide_smoke.py:
python3 -m unittest discover -s tests/tools"""

import io
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools'))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'ci'))
import package  # noqa: E402
import ide_smoke  # noqa: E402


def write(path, text=''):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        f.write(text)


def read(path):
    with open(path, encoding='utf-8') as f:
        return f.read()


class PackageTest(unittest.TestCase):

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp = self._tmp.name
        self.addCleanup(self._tmp.cleanup)
        # A small stand-in for ide/Tools.
        self.ide = os.path.join(self.tmp, 'ide-tools')
        write(os.path.join(self.ide, 'Toolset', 'home.rev'), 'home')
        write(os.path.join(self.ide, 'Plugins', 'p.rev'), 'plugin')
        write(os.path.join(self.ide, 'Externals', 'Externals.txt'), 'Speech,revspeech.bundle\r')
        write(os.path.join(self.ide, 'Resources', 'Sample Icons', 'genericapp.ico'), 'ico')
        write(os.path.join(self.ide, 'Toolset', '.DS_Store'), 'finder')
        saved = package.IDE_TOOLS
        package.IDE_TOOLS = self.ide
        self.addCleanup(setattr, package, 'IDE_TOOLS', saved)

    def make_bin(self, name, leave_out=()):
        platform, arch = package.platform_of(name)
        folder = os.path.join(self.tmp, name)
        files, _ = package.layout(platform, arch)
        for src in {s for s, _ in files} - set(leave_out):
            write(os.path.join(folder, src), 'built ' + src)
        write(os.path.join(folder, 'oxtl7.dbg' if platform == 'linux' else 'oxtl7.pdb'), 'symbols')
        return folder

    def run_package(self, bin_folder):
        out = os.path.join(self.tmp, 'out')
        with redirect_stdout(io.StringIO()):
            package.package(bin_folder, out)
        return out

    def test_platform_comes_from_the_folder_name(self):
        self.assertEqual(package.platform_of('linux-x86_64-bin'), ('linux', 'x86_64'))
        self.assertEqual(package.platform_of('some/where/win-x64-bin/'), ('win', 'x64'))
        for bad in ('linux-x86_64', 'mac-bin', 'linux-sparc-bin', 'win-x64-out'):
            with self.assertRaises(SystemExit):
                package.platform_of(bad)

    def test_linux_package_has_the_ide_beside_the_engine(self):
        out = self.run_package(self.make_bin('linux-x86_64-bin'))
        self.assertEqual(read(os.path.join(out, 'oxtl7')), 'built oxtl7')
        self.assertTrue(os.access(os.path.join(out, 'oxtl7'), os.X_OK))
        self.assertEqual(read(os.path.join(out, 'Toolset', 'home.rev')), 'home')
        self.assertTrue(os.path.isfile(os.path.join(out, 'Plugins', 'p.rev')))
        self.assertFalse(os.path.exists(os.path.join(out, 'Toolset', '.DS_Store')))
        self.assertFalse(os.path.exists(os.path.join(out, 'oxtl7.dbg')))
        for helper in ('revpdfprinter.so', 'revsecurity.so'):
            self.assertTrue(os.path.isfile(os.path.join(out, helper)))

    def test_externals_and_their_lists_follow_installer_package_txt(self):
        out = self.run_package(self.make_bin('linux-x86_64-bin'))
        for base in (out, os.path.join(out, 'Runtime', 'Linux', 'x86-64')):
            ext = os.path.join(base, 'Externals')
            self.assertEqual(read(os.path.join(ext, 'Externals.txt')),
                             'XML,revxml.so\nRevolution Zip,revzip.so\nDatabase,revdb.so\n')
            self.assertEqual(read(os.path.join(ext, 'Database Drivers', 'Database Drivers.txt')),
                             'MySQL,dbmysql.so\nODBC,dbodbc.so\nPostgreSQL,dbpostgresql.so\n'
                             'SqLite,dbsqlite.so\n')
            for name in ('revxml.so', 'revzip.so', 'revdb.so'):
                self.assertEqual(read(os.path.join(ext, name)), 'built ' + name)
            for name in ('dbmysql.so', 'dbodbc.so', 'dbpostgresql.so', 'dbsqlite.so'):
                self.assertTrue(os.path.isfile(os.path.join(ext, 'Database Drivers', name)))

    def test_runtime_holds_the_standalone_engine(self):
        out = self.run_package(self.make_bin('linux-arm64-bin'))
        runtime = os.path.join(out, 'Runtime', 'Linux', 'arm64')
        self.assertEqual(read(os.path.join(runtime, 'Standalone')), 'built standalone-community')
        self.assertTrue(os.path.isfile(os.path.join(runtime, 'Support', 'revsecurity.so')))

    def test_windows_package(self):
        out = self.run_package(self.make_bin('win-x64-bin'))
        self.assertTrue(os.path.isfile(os.path.join(out, 'oxtl7.exe')))
        self.assertFalse(os.path.exists(os.path.join(out, 'oxtl7.pdb')))
        runtime = os.path.join(out, 'Runtime', 'Windows', 'x86-64')
        self.assertEqual(read(os.path.join(runtime, 'Standalone.exe')),
                         'built standalone-community.exe')
        for name in package.WIN_MANIFESTS:
            self.assertTrue(os.path.isfile(os.path.join(runtime, name)))
        self.assertTrue(os.path.isfile(os.path.join(runtime, 'Support', 'Sample Icons', 'genericapp.ico')))
        lines = read(os.path.join(out, 'Externals', 'Externals.txt')).splitlines()
        self.assertIn('Browser,revbrowser.dll', lines)
        self.assertIn('Database,revdb.dll', lines)

    def test_the_macos_list_from_ide_tools_is_replaced(self):
        out = self.run_package(self.make_bin('linux-x86_64-bin'))
        self.assertNotIn('bundle', read(os.path.join(out, 'Externals', 'Externals.txt')))

    def test_a_missing_build_file_is_refused(self):
        folder = self.make_bin('linux-x86_64-bin', leave_out=['revxml.so'])
        with self.assertRaises(SystemExit) as caught:
            self.run_package(folder)
        self.assertIn('revxml.so', str(caught.exception))
        self.assertFalse(os.path.exists(os.path.join(self.tmp, 'out')))

    def test_an_earlier_package_is_replaced_but_no_other_folder(self):
        folder = self.make_bin('linux-x86_64-bin')
        out = self.run_package(folder)
        write(os.path.join(out, 'stale.txt'), 'old')
        self.run_package(folder)
        self.assertFalse(os.path.exists(os.path.join(out, 'stale.txt')))
        other = os.path.join(self.tmp, 'other')
        write(os.path.join(other, 'keep.txt'), 'mine')
        with self.assertRaises(SystemExit), redirect_stdout(io.StringIO()):
            package.package(folder, other)
        self.assertEqual(read(os.path.join(other, 'keep.txt')), 'mine')

    def test_revandroid_is_copied_only_when_built(self):
        folder = self.make_bin('linux-x86_64-bin')
        out = self.run_package(folder)
        self.assertFalse(os.path.exists(os.path.join(out, 'Externals', 'revandroid.so')))
        write(os.path.join(folder, 'revandroid.so'), 'android')
        out = self.run_package(folder)
        self.assertTrue(os.path.isfile(os.path.join(out, 'Externals', 'revandroid.so')))

    def test_every_runtime_folder_is_one_the_standalone_builder_knows(self):
        builder = os.path.join(HERE, '..', '..', 'ide', 'Tools', 'Toolset', 'libraries',
                               'revsaveasstandalone.livecodescript')
        if not os.path.isfile(builder):
            self.skipTest('no ide/Tools in this checkout')
        text = read(builder)
        for platform_folder, arch_folder in package.RUNTIME_FOLDERS.values():
            self.assertIn('"%s/%s"' % (platform_folder, arch_folder), text)


class IdeSmokeReportTest(unittest.TestCase):

    def test_a_report_with_every_external_passes(self):
        report = '7.4.1\n/x/Externals/revxml.so\n/x/Externals/revzip.so\n/x/Externals/revdb.so\n'
        self.assertEqual(ide_smoke.check_report(report, ['revxml.so', 'revzip.so', 'revdb.so']), [])

    def test_windows_paths_and_line_endings(self):
        report = '7.4.1\r\nC:\\OXTB7\\Externals\\revxml.dll\r\n'
        self.assertEqual(ide_smoke.check_report(report, ['revxml.dll']), [])

    def test_a_missing_external_fails(self):
        problems = ide_smoke.check_report('7.4.1\n/x/revxml.so\n', ['revxml.so', 'revdb.so'])
        self.assertEqual(problems, ['the IDE did not load the external revdb.so'])

    def test_an_empty_report_fails(self):
        self.assertTrue(ide_smoke.check_report('\n', ['revxml.so']))


if __name__ == '__main__':
    unittest.main()
