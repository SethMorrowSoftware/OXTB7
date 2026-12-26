"""Tests for tools/runtimes.py: python3 -m unittest discover -s tests/tools"""

import io
import os
import stat
import sys
import tarfile
import tempfile
import unittest
import zipfile
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools'))
import runtimes  # noqa: E402


def add_tar(tar, name, data=b'', mode=0o644, link=None):
    info = tarfile.TarInfo(name)
    if link:
        info.type = tarfile.SYMTYPE
        info.linkname = link
        tar.addfile(info)
        return
    info.size = len(data)
    info.mode = mode
    tar.addfile(info, io.BytesIO(data))


class Gather(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dist = self.tmp.name
        with tarfile.open(os.path.join(self.dist, 'OXTB7-linux-x86_64.tar.gz'), 'w:gz') as tar:
            add_tar(tar, 'OXTB7-linux-x86_64/oxtb7', b'ide', 0o755)
            add_tar(tar, 'OXTB7-linux-x86_64/Toolset/home.rev', b'home')
            add_tar(tar, 'OXTB7-linux-x86_64/Runtime/Linux/x86-64/Standalone', b'lin', 0o755)
            add_tar(tar, 'OXTB7-linux-x86_64/Runtime/SteamOS/x86-64/Standalone', b'lin', 0o755)
            add_tar(tar, 'OXTB7-linux-x86_64/Runtime/SteamOS/x86-64/lib/libgtk-x11-2.0.so.0', b'gtk', 0o755)
            add_tar(tar, 'OXTB7-linux-x86_64/Runtime/SteamOS/x86-64/lib/licenses/README.txt', b'whose')
            add_tar(tar, 'OXTB7-linux-x86_64/License Agreement.txt', b'the GPL')
            add_tar(tar, 'OXTB7-linux-x86_64/Open Source Licenses.txt', b'the others')
        with zipfile.ZipFile(os.path.join(self.dist, 'OXTB7-windows-x64.zip'), 'w') as z:
            z.writestr('OXTB7-windows-x64/oxtb7.exe', b'ide')
            z.writestr('OXTB7-windows-x64\\Runtime\\Windows\\x86-64\\Standalone.exe', b'win')
            z.writestr('OXTB7-windows-x64/License Agreement.txt', b'the GPL')
        with zipfile.ZipFile(os.path.join(self.dist, 'OXTB7-mac.zip'), 'w') as z:
            for arch in ('x86-64', 'arm64'):
                base = 'oxtb7.app/Contents/Tools/Runtime/Mac OS X/%s/Standalone.app/Contents/' % arch
                info = zipfile.ZipInfo(base + 'MacOS/Standalone-Community')
                info.create_system = 3
                info.external_attr = (stat.S_IFREG | 0o755) << 16
                z.writestr(info, b'mac')
                link = zipfile.ZipInfo(base + 'Frameworks/Current')
                link.create_system = 3
                link.external_attr = (stat.S_IFLNK | 0o777) << 16
                z.writestr(link, b'A')
            # a Runtime folder deeper in the IDE is not the package's
            z.writestr('oxtb7.app/Contents/Tools/Toolset/x/Runtime/y/Standalone', b'no')
            z.writestr('oxtb7.app/Contents/Tools/Open Source Licenses.txt', b'the others')
            # nor is a licence file there
            z.writestr('oxtb7.app/Contents/Tools/Toolset/x/License Agreement.txt', b'no')
        bsd = os.path.join(self.dist, 'runtime-freebsd-x86_64', 'Runtime', 'FreeBSD', 'x86-64')
        os.makedirs(bsd)
        with open(os.path.join(bsd, 'Standalone'), 'wb') as f:
            f.write(b'bsd')
        os.chmod(os.path.join(bsd, 'Standalone'), 0o755)

    def tearDown(self):
        self.tmp.cleanup()

    def test_every_platforms_runtime_is_gathered(self):
        files = runtimes.gather(self.dist)
        self.assertEqual(runtimes.engines(files), [
            'FreeBSD/x86-64', 'Linux/x86-64', 'Mac OS X/arm64', 'Mac OS X/x86-64',
            'SteamOS/x86-64', 'Windows/x86-64'])
        self.assertNotIn('Runtime/y/Standalone', files)
        self.assertFalse(any('oxtb7' in n or 'Toolset' in n for n in files))
        self.assertIn('Runtime/SteamOS/x86-64/lib/libgtk-x11-2.0.so.0', files)

    def test_the_zip_keeps_modes_and_links(self):
        out = os.path.join(self.dist, 'OXTB7-runtimes.zip')
        runtimes.write(runtimes.gather(self.dist), out)
        with zipfile.ZipFile(out) as z:
            modes = {i.filename: i.external_attr >> 16 for i in z.infolist()}
            self.assertEqual(modes['Runtime/Linux/x86-64/Standalone'] & 0o777, 0o755)
            if os.name != 'nt':  # Windows' files have no executable bit to keep
                self.assertEqual(modes['Runtime/FreeBSD/x86-64/Standalone'] & 0o777, 0o755)
            link = 'Runtime/Mac OS X/arm64/Standalone.app/Contents/Frameworks/Current'
            self.assertTrue(stat.S_ISLNK(modes[link]))
            self.assertEqual(z.read(link), b'A')
            readme = z.read('README.txt').decode()
            self.assertIn('My OXTB', readme)
            self.assertIn('FreeBSD/x86-64', readme)
        # a second run reads its own zip as no download
        self.assertEqual(runtimes.engines(runtimes.gather(self.dist))[0], 'FreeBSD/x86-64')

    def test_the_licences_come_along(self):
        out = os.path.join(self.dist, 'OXTB7-runtimes.zip')
        with redirect_stdout(io.StringIO()):
            self.assertEqual(runtimes.main(['', self.dist, out]), 0)
        with zipfile.ZipFile(out) as z:
            self.assertEqual(z.read('Runtime/Licenses/License Agreement.txt'), b'the GPL')
            self.assertEqual(z.read('Runtime/Licenses/Open Source Licenses.txt'), b'the others')
            # and the ones that travel with the GTK 2 of a SteamOS standalone
            self.assertEqual(z.read('Runtime/SteamOS/x86-64/lib/licenses/README.txt'), b'whose')
            readme = z.read('README.txt').decode()
            for name in runtimes.LICENCES:
                self.assertIn('Runtime/Licenses/' + name, readme)
            self.assertIn('https://github.com/SethMorrowSoftware/OXTB7', readme)
        # they are the files every package has at its top (tools/package.py
        # copies all of ide/Tools)
        for name in runtimes.LICENCES:
            self.assertTrue(os.path.isfile(os.path.join(HERE, '..', '..', 'ide', 'Tools', name)), name)

    def test_engines_without_the_licences_stop_it(self):
        with tempfile.TemporaryDirectory() as dist:
            with tarfile.open(os.path.join(dist, 'OXTB7-linux-x86_64.tar.gz'), 'w:gz') as tar:
                add_tar(tar, 'OXTB7-linux-x86_64/Runtime/Linux/x86-64/Standalone', b'lin', 0o755)
                add_tar(tar, 'OXTB7-linux-x86_64/License Agreement.txt', b'the GPL')
            with self.assertRaises(SystemExit) as e:
                runtimes.main(['', dist, os.path.join(dist, 'OXTB7-runtimes.zip')])
            self.assertIn('no Open Source Licenses.txt in any download', str(e.exception))

    def test_a_folder_with_no_engines_stops_it(self):
        with tempfile.TemporaryDirectory() as dist:
            with tarfile.open(os.path.join(dist, 'OXTB7-linux-x86_64.tar.gz'), 'w:gz') as tar:
                for name in runtimes.LICENCES:
                    add_tar(tar, 'OXTB7-linux-x86_64/' + name, b'text')
            with self.assertRaises(SystemExit) as e:
                runtimes.main(['', dist, os.path.join(dist, 'OXTB7-runtimes.zip')])
            self.assertIn('no Runtime folder', str(e.exception))

    def test_two_different_files_at_one_place_stop_it(self):
        with tarfile.open(os.path.join(self.dist, 'OXTB7-linux-arm64.tar.gz'), 'w:gz') as tar:
            add_tar(tar, 'OXTB7-linux-arm64/Runtime/Linux/x86-64/Standalone', b'other', 0o755)
        with self.assertRaises(SystemExit) as e:
            runtimes.gather(self.dist)
        self.assertIn('Runtime/Linux/x86-64/Standalone', str(e.exception))


class IdeFindsThem(unittest.TestCase):
    def test_the_builder_falls_back_to_the_users_runtime_folder(self):
        path = os.path.join(HERE, '..', '..', 'ide', 'Tools', 'Toolset', 'libraries',
                            'revsaveasstandalone.livecodescript')
        with open(path, encoding='utf-8') as f:
            text = f.read()
        self.assertIn('private command revUserRuntimeFallback @rEngines, pPlatform, pRuntime', text)
        self.assertIn('revUserRuntimeFallback tEngineSourceFile, tPlatform, revEnvironmentRuntimePath()',
                      text)


if __name__ == '__main__':
    unittest.main()
