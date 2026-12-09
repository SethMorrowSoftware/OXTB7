"""Tests for tools/prebuilts.py: python3 -m unittest discover -s tests/tools"""

import io
import os
import pathlib
import sys
import tarfile
import tempfile
import unittest
from contextlib import redirect_stdout

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools'))
import prebuilts  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        f.write(text)


class PrebuiltsTest(unittest.TestCase):

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp = self._tmp.name
        self.addCleanup(self._tmp.cleanup)
        self._env = os.environ.get('OXTB7_PREBUILTS_URL')
        self.addCleanup(self._restore_env)

    def _restore_env(self):
        if self._env is None:
            os.environ.pop('OXTB7_PREBUILTS_URL', None)
        else:
            os.environ['OXTB7_PREBUILTS_URL'] = self._env

    def quiet(self, fn, *args):
        with redirect_stdout(io.StringIO()):
            return fn(*args)

    def make_source(self):
        """A prebuilt/ folder with include/ and two platforms."""
        src = os.path.join(self.tmp, 'src')
        write(os.path.join(src, 'include', 'openssl', 'ssl.h'), '/* ssl */\n')
        write(os.path.join(src, 'lib', 'linux', 'x86_64', 'libcurl.a'), 'curl-x86_64')
        write(os.path.join(src, 'lib', 'linux', 'x86_64', 'libicudata.a.bak-1'), 'old')
        write(os.path.join(src, 'lib', 'linux', 'x86_64', '.DS_Store'), 'finder')
        write(os.path.join(src, 'lib', 'win32', 'x64', 'libcurl_a.lib'), 'curl-win')
        return src

    def pack_and_version(self):
        src = self.make_source()
        out = os.path.join(self.tmp, 'assets')
        sums = self.quiet(prebuilts.pack, src, out)
        versions = os.path.join(self.tmp, 'oxtb7')
        write(versions, '# test\nrelease prebuilts-test\n' +
              ''.join('%s %s\n' % (h, n) for n, h in sorted(sums.items())))
        os.environ['OXTB7_PREBUILTS_URL'] = pathlib.Path(out).as_uri()
        return out, versions, sums

    def test_pack_makes_one_asset_per_platform_present(self):
        out, _, sums = self.pack_and_version()
        self.assertEqual(sorted(sums), ['prebuilt-include.tar.xz',
                                        'prebuilt-linux-x86_64.tar.xz',
                                        'prebuilt-win32-x64.tar.xz'])
        with tarfile.open(os.path.join(out, 'prebuilt-linux-x86_64.tar.xz')) as tar:
            names = tar.getnames()
            self.assertIn('lib/linux/x86_64/libcurl.a', names)
            self.assertFalse([n for n in names if '.bak' in n or '.DS_Store' in n])
            for member in tar.getmembers():
                self.assertEqual((member.uid, member.mtime), (0, 0))

    def test_pack_is_reproducible(self):
        src = self.make_source()
        first = self.quiet(prebuilts.pack, src, os.path.join(self.tmp, 'a'))
        second = self.quiet(prebuilts.pack, src, os.path.join(self.tmp, 'b'))
        self.assertEqual(first, second)

    def test_fetch_unpacks_the_platform_and_include(self):
        _, versions, _ = self.pack_and_version()
        dest = os.path.join(self.tmp, 'prebuilt')
        self.quiet(prebuilts.fetch, ['linux-x86_64'], versions, dest)
        self.assertTrue(os.path.isfile(os.path.join(dest, 'include', 'openssl', 'ssl.h')))
        with open(os.path.join(dest, 'lib', 'linux', 'x86_64', 'libcurl.a')) as f:
            self.assertEqual(f.read(), 'curl-x86_64')
        self.assertFalse(os.path.exists(os.path.join(dest, 'lib', 'win32')))

    def test_second_fetch_uses_the_stamp(self):
        _, versions, _ = self.pack_and_version()
        dest = os.path.join(self.tmp, 'prebuilt')
        self.quiet(prebuilts.fetch, ['linux-x86_64'], versions, dest)
        os.environ['OXTB7_PREBUILTS_URL'] = pathlib.Path(self.tmp, 'nowhere').as_uri()
        out = io.StringIO()
        with redirect_stdout(out):
            prebuilts.fetch(['linux-x86_64'], versions, dest)
        self.assertIn('already unpacked', out.getvalue())

    def test_a_wrong_checksum_is_refused_and_nothing_unpacked(self):
        _, versions, sums = self.pack_and_version()
        with open(versions, encoding='utf-8') as f:
            text = f.read()
        write(versions, text.replace(sums['prebuilt-linux-x86_64.tar.xz'], '0' * 64))
        dest = os.path.join(self.tmp, 'prebuilt')
        with self.assertRaises(SystemExit) as cm:
            self.quiet(prebuilts.fetch, ['linux-x86_64'], versions, dest)
        self.assertIn('SHA-256', str(cm.exception))
        self.assertFalse(os.path.exists(os.path.join(dest, 'lib', 'linux')))
        self.assertFalse(os.path.exists(
            os.path.join(dest, 'downloads', 'prebuilt-linux-x86_64.tar.xz')))

    def test_a_platform_missing_from_the_versions_file_is_an_error(self):
        _, versions, _ = self.pack_and_version()
        with self.assertRaises(SystemExit) as cm:
            self.quiet(prebuilts.fetch, ['mac'], versions, os.path.join(self.tmp, 'p'))
        self.assertIn('prebuilt-mac.tar.xz', str(cm.exception))

    def test_versions_file_needs_a_release_and_well_formed_lines(self):
        path = os.path.join(self.tmp, 'v')
        write(path, '%s prebuilt-mac.tar.xz\n' % ('a' * 64))
        with self.assertRaises(SystemExit):
            prebuilts.read_versions(path)
        write(path, 'release r1\nnot-a-checksum prebuilt-mac.tar.xz\n')
        with self.assertRaises(SystemExit):
            prebuilts.read_versions(path)
        write(path, 'release r1\n\n# comment\n%s prebuilt-mac.tar.xz\n' % ('b' * 64))
        self.assertEqual(prebuilts.read_versions(path),
                         ('r1', {'prebuilt-mac.tar.xz': 'b' * 64}))

    def make_tar(self, name, add):
        path = os.path.join(self.tmp, name)
        with tarfile.open(path, 'w:xz') as tar:
            add(tar)
        return path

    def test_safe_extract_refuses_paths_outside_the_folder(self):
        def add(tar):
            data = b'x'
            info = tarfile.TarInfo('../escape.txt')
            info.size = len(data)
            tar.addfile(info, io.BytesIO(data))
        archive = self.make_tar('bad.tar.xz', add)
        dest = os.path.join(self.tmp, 'dest')
        os.makedirs(dest)
        with self.assertRaises(SystemExit):
            prebuilts.safe_extract(archive, dest)
        self.assertFalse(os.path.exists(os.path.join(self.tmp, 'escape.txt')))

    def test_safe_extract_refuses_links(self):
        def add(tar):
            info = tarfile.TarInfo('lib/link')
            info.type = tarfile.SYMTYPE
            info.linkname = '/etc/passwd'
            tar.addfile(info)
        archive = self.make_tar('link.tar.xz', add)
        dest = os.path.join(self.tmp, 'dest')
        os.makedirs(dest)
        with self.assertRaises(SystemExit):
            prebuilts.safe_extract(archive, dest)
        self.assertFalse(os.path.lexists(os.path.join(dest, 'lib', 'link')))

    def test_asset_url_defaults_to_the_github_release(self):
        os.environ.pop('OXTB7_PREBUILTS_URL', None)
        self.assertEqual(
            prebuilts.asset_url('prebuilts-1', 'prebuilt-mac.tar.xz'),
            'https://github.com/SethMorrowSoftware/OXTB7/releases/download/'
            'prebuilts-1/prebuilt-mac.tar.xz')
        os.environ['OXTB7_PREBUILTS_URL'] = 'https://mirror.example/oxtb7/'
        self.assertEqual(prebuilts.asset_url('x', 'a.tar.xz'),
                         'https://mirror.example/oxtb7/a.tar.xz')

    def test_every_platform_has_a_versions_entry(self):
        if not os.path.exists(prebuilts.VERSIONS):
            self.skipTest('no prebuilt/versions/oxtb7 yet')
        _, sums = prebuilts.read_versions()
        for platform in prebuilts.PLATFORMS:
            self.assertIn(prebuilts.asset_name(platform), sums)
        self.assertIn('prebuilt-include.tar.xz', sums)


class CheckBuildOutputTest(unittest.TestCase):

    def setUp(self):
        sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                        '..', '..', 'tools', 'ci'))
        import check_build_output
        self.cbo = check_build_output
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)

    def test_platform_comes_from_the_folder_name(self):
        win = self.cbo.expected_files('win-x64-bin')
        linux = self.cbo.expected_files('/x/linux-arm64-bin/')
        self.assertIn('oxtl7.exe', win)
        self.assertIn('revbrowser.dll', win)
        self.assertIn('server-community', linux)
        self.assertIn('revsecurity.so', linux)
        self.assertNotIn('revbrowser.so', linux)
        with self.assertRaises(SystemExit):
            self.cbo.expected_files('mac-bin')

    def test_a_missing_file_fails_the_check(self):
        folder = os.path.join(self._tmp.name, 'linux-x86_64-bin')
        os.makedirs(folder)
        files = self.cbo.expected_files(folder)
        for name in files:
            open(os.path.join(folder, name), 'w').close()
        with redirect_stdout(io.StringIO()):
            self.assertEqual(self.cbo.main(['check', folder]), 0)
            os.remove(os.path.join(folder, files[-1]))
            self.assertEqual(self.cbo.main(['check', folder]), 1)


if __name__ == '__main__':
    unittest.main()
