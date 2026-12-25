"""Tests for tools/build_prebuilts.py: python3 -m unittest discover -s tests/tools"""

import hashlib
import io
import json
import os
import re
import subprocess
import sys
import tarfile
import tempfile
import unittest
from contextlib import redirect_stdout

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools'))
import build_prebuilts as bp  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def write(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb' if isinstance(data, bytes) else 'w') as f:
        f.write(data)


def readb(path):
    with open(path, 'rb') as f:
        return f.read()


def read(path):
    with open(path, encoding='utf-8') as f:
        return f.read()


class FakeResponse(io.BytesIO):
    def __enter__(self):
        return self

    def __exit__(self, *a):
        self.close()


class BuildPrebuiltsTest(unittest.TestCase):

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp = self._tmp.name
        self.addCleanup(self._tmp.cleanup)

    # --- sources -------------------------------------------------------

    def test_sources_file_names_official_https_downloads(self):
        sources = bp.read_sources()
        self.assertEqual(set(sources), {'openssl', 'curl', 'icu'})
        version, url, _ = sources['openssl']
        self.assertTrue(version.startswith('3.5.'), version)
        self.assertTrue(url.startswith('https://github.com/openssl/openssl/releases/download/'))
        self.assertTrue(sources['curl'][1].startswith('https://github.com/curl/curl/releases/download/'))
        # the ICU the other platforms' libraries are, and the engine's
        # functions are named after (u_strToUpper_58)
        self.assertEqual(sources['icu'][0], '58.2')
        self.assertTrue(sources['icu'][1].startswith('https://github.com/unicode-org/icu/releases/download/'))

    def test_sources_file_refuses_a_line_without_a_checksum(self):
        path = os.path.join(self.tmp, 'sources')
        write(path, 'openssl 3.5.9 https://example.org/o.tar.gz\n')
        with self.assertRaises(SystemExit):
            bp.read_sources(path)

    def test_sources_file_refuses_plain_http(self):
        path = os.path.join(self.tmp, 'sources')
        write(path, 'openssl 3.5.9 http://example.org/o.tar.gz %s\n' % ('0' * 64))
        with self.assertRaises(SystemExit):
            bp.read_sources(path)

    def test_fetch_accepts_a_matching_download_and_reuses_it(self):
        data = b'the source'
        sources = {'x': ('1', 'https://example.org/x-1.tar.gz', hashlib.sha256(data).hexdigest())}
        calls = []

        def urlopen(url):
            calls.append(url)
            return FakeResponse(data)
        path = bp.fetch_source('x', self.tmp, sources, urlopen)
        self.assertEqual(readb(path), data)
        bp.fetch_source('x', self.tmp, sources, urlopen)
        self.assertEqual(len(calls), 1)

    def test_fetch_refuses_a_download_that_does_not_match(self):
        sources = {'x': ('1', 'https://example.org/x-1.tar.gz', '0' * 64)}
        with self.assertRaises(SystemExit) as cm:
            bp.fetch_source('x', self.tmp, sources, lambda url: FakeResponse(b'tampered'))
        self.assertIn('refused', str(cm.exception))
        self.assertFalse(os.path.exists(os.path.join(self.tmp, 'downloads', 'x-1.tar.gz')))

    def test_unpack_refuses_a_member_outside_the_folder(self):
        archive = os.path.join(self.tmp, 'bad.tar.gz')
        with tarfile.open(archive, 'w:gz') as tar:
            info = tarfile.TarInfo('../escape.txt')
            info.size = 1
            tar.addfile(info, io.BytesIO(b'x'))
        with self.assertRaises(SystemExit):
            bp.unpack(archive, os.path.join(self.tmp, 'out'))
        self.assertFalse(os.path.exists(os.path.join(self.tmp, 'escape.txt')))

    def test_unpack_returns_the_top_folder(self):
        archive = os.path.join(self.tmp, 'ok.tar.gz')
        with tarfile.open(archive, 'w:gz') as tar:
            info = tarfile.TarInfo('lib-1.0/README')
            info.size = 2
            tar.addfile(info, io.BytesIO(b'hi'))
        top = bp.unpack(archive, os.path.join(self.tmp, 'out'))
        self.assertEqual(read(os.path.join(top, 'README')), 'hi')

    # --- configuration.h ----------------------------------------------

    def test_dispatch_names_only_available_configurations(self):
        text = bp.configuration_dispatch({'linux-x86_64': 'a', 'win32-x64': 'b'})
        self.assertIn('#  include "configuration-linux-x86_64.h"', text)
        self.assertIn('#  include "configuration-win32-x64.h"', text)
        self.assertNotIn('configuration-mac', text)
        self.assertIn('#  error', text)
        # Windows comes before the generic x86_64 test (MSVC on x64 does not
        # define __x86_64__, but clang-cl does).
        self.assertLess(text.index('win32-x64'), text.index('linux-x86_64'))

    def test_dispatch_puts_mac_before_linux(self):
        text = bp.configuration_dispatch({k: '' for k in ('linux-x86_64', 'mac-x86_64', 'mac-arm64', 'linux-arm64')})
        self.assertLess(text.index('mac-x86_64'), text.index('linux-x86_64'))
        self.assertLess(text.index('mac-arm64'), text.index('linux-arm64'))

    def test_dispatch_compiles_to_the_right_configuration(self):
        cc = None
        for c in ('cc', 'gcc', 'clang'):
            if subprocess.run(['which', c], capture_output=True).returncode == 0:
                cc = c
                break
        if cc is None:
            self.skipTest('no C compiler')
        inc = os.path.join(self.tmp, 'openssl')
        configs = {}
        for name in ('linux-x86_64', 'linux-arm64', 'linux-x86', 'linux-arm'):
            p = os.path.join(self.tmp, 'c-' + name)
            write(p, 'static const char *which = "%s";\n' % name)
            configs[name] = p
        write(os.path.join(self.tmp, 'h', 'x'), '')
        bp.write_headers(os.path.join(self.tmp, 'h'), configs, inc)
        out = subprocess.run([cc, '-E', '-I', self.tmp, '-x', 'c', '-'],
                             input='#include <openssl/configuration.h>\n',
                             capture_output=True, text=True, check=True).stdout
        m = re.search(r'which = "([^"]+)"', out)
        import platform
        machine = platform.machine()
        expected = {'x86_64': 'linux-x86_64', 'AMD64': 'linux-x86_64',
                    'aarch64': 'linux-arm64', 'arm64': 'linux-arm64'}.get(machine)
        if expected is None or sys.platform != 'linux':
            self.skipTest('not a Linux x86_64 or arm64 host')
        self.assertEqual(m.group(1), expected)

    # --- assemble ------------------------------------------------------

    def _built(self, name, folder, libs, config, curl=True, header=b'same'):
        b = os.path.join(self.tmp, 'built-' + name)
        for lib in libs:
            write(os.path.join(b, 'lib', folder, lib), b'new ' + lib.encode())
        write(os.path.join(b, 'include', 'openssl', 'evp.h'), header)
        write(os.path.join(b, 'include', 'configuration-%s.h' % config), 'conf ' + config)
        if curl:
            write(os.path.join(b, 'include', 'curl', 'curl.h'), 'curl 8')
        return b

    def _old(self):
        old = os.path.join(self.tmp, 'old')
        for lib in ('libcustomcrypto.a', 'libcustomssl.a', 'libcurl.a', 'libicuuc.a'):
            write(os.path.join(old, 'lib', 'linux', 'x86', lib), b'old')
        for lib in ('libcrypto.a', 'libssl.a'):  # stale 1.1.1 copies
            write(os.path.join(old, 'lib', 'linux', 'x86', lib), b'old')
        for lib in ('libeay32.lib', 'ssleay32.lib', 'libcustomcrypto.lib',
                    'libcurl_a.lib', 'revsecurity.def', 'sicuuc.lib'):
            write(os.path.join(old, 'lib', 'win32', 'x86', lib), b'old')
        write(os.path.join(old, 'lib', 'haiku', 'x86_64', 'libcustomcrypto.a'), b'old')
        write(os.path.join(old, 'include', 'openssl', 'opensslconf.h'), '1.1.1')
        write(os.path.join(old, 'include', 'unicode', 'uchar.h'), 'icu')
        write(os.path.join(old, 'include', 'curl', 'curl.h'), 'curl 7')
        return old

    def test_assemble_replaces_openssl_and_curl_and_keeps_icu(self):
        out = os.path.join(self.tmp, 'out')
        bp.assemble(self._old(), out, [
            self._built('lx86', 'linux/x86', ['libcustomcrypto.a', 'libcustomssl.a', 'libcurl.a'], 'linux-x86'),
            self._built('w86', 'win32/x86', ['libeay32.lib', 'ssleay32.lib', 'libcurl_a.lib'], 'win32-x86'),
        ])
        lx = os.path.join(out, 'lib', 'linux', 'x86')
        self.assertEqual(sorted(os.listdir(lx)), ['libcurl.a', 'libcustomcrypto.a', 'libcustomssl.a', 'libicuuc.a'])
        self.assertEqual(readb(os.path.join(lx, 'libcustomcrypto.a')), b'new libcustomcrypto.a')
        self.assertEqual(readb(os.path.join(lx, 'libicuuc.a')), b'old')
        w = os.path.join(out, 'lib', 'win32', 'x86')
        # The old revsecurity.def goes: the build makes it from ssl.stubs
        self.assertEqual(sorted(os.listdir(w)), ['libcurl_a.lib', 'libeay32.lib', 'sicuuc.lib', 'ssleay32.lib'])
        # A platform nothing was built for is left as it was
        self.assertTrue(os.path.exists(os.path.join(out, 'lib', 'haiku', 'x86_64', 'libcustomcrypto.a')))
        inc = os.path.join(out, 'include')
        self.assertEqual(sorted(os.listdir(os.path.join(inc, 'openssl'))),
                         ['configuration-linux-x86.h', 'configuration-win32-x86.h', 'configuration.h', 'evp.h'])
        self.assertEqual(read(os.path.join(inc, 'curl', 'curl.h')), 'curl 8')
        self.assertEqual(read(os.path.join(inc, 'unicode', 'uchar.h')), 'icu')

    def test_assemble_refuses_headers_that_differ_between_builds(self):
        with self.assertRaises(SystemExit):
            bp.assemble(self._old(), os.path.join(self.tmp, 'out'), [
                self._built('a', 'linux/x86', ['libcustomcrypto.a'], 'linux-x86'),
                self._built('b', 'linux/arm', ['libcustomcrypto.a'], 'linux-arm', header=b'other'),
            ])

    def test_assemble_accepts_crlf_headers_and_writes_lf(self):
        # The Windows builds write some generated headers with CRLF
        out = os.path.join(self.tmp, 'out')
        w = self._built('w', 'win32/x86', ['libeay32.lib'], 'win32-x86', header=b'Generated by makefile from include\\openssl\\a.h.in\r\nb\r\n')
        write(os.path.join(w, 'include', 'openssl', '__DECC_INCLUDE_PROLOGUE.H'), b'vms')
        bp.assemble(self._old(), out, [
            w, self._built('l', 'linux/x86', ['libcustomcrypto.a'], 'linux-x86', header=b'Generated by Makefile from include/openssl/a.h.in\nb\n'),
        ])
        inc = os.path.join(out, 'include', 'openssl')
        self.assertEqual(readb(os.path.join(inc, 'evp.h')), b'Generated by Makefile from include/openssl/a.h.in\nb\n')
        self.assertFalse(os.path.exists(os.path.join(inc, '__DECC_INCLUDE_PROLOGUE.H')))

    def test_assemble_keeps_curl_headers_when_a_build_has_none(self):
        out = os.path.join(self.tmp, 'out')
        bp.assemble(self._old(), out, [
            self._built('m', 'mac', ['libcustomcrypto.a', 'libcustomssl.a'], 'mac-arm64', curl=False),
        ])
        self.assertEqual(read(os.path.join(out, 'include', 'curl', 'curl.h')), 'curl 7')

    def test_assemble_refuses_an_existing_output(self):
        out = os.path.join(self.tmp, 'out')
        os.makedirs(out)
        with self.assertRaises(SystemExit):
            bp.assemble(self._old(), out, [self._built('a', 'linux/x86', ['libcurl.a'], 'linux-x86')])

    def _armv6(self, conf='conf linux-arm', header=b'same'):
        b = self._built('v6', 'linux/armv6', ['libcustomcrypto.a', 'libcurl.a', 'libicuuc.a'], 'linux-armv6',
                        header=header)
        write(os.path.join(b, 'include', 'configuration-linux-armv6.h'), conf)
        return b

    def test_assemble_shares_the_arm_configuration_with_armv6(self):
        # The headers every platform compiles against stay as they are: a
        # compiler for ARMv6 takes linux-arm's configuration, the same file
        out = os.path.join(self.tmp, 'out')
        bp.assemble(self._old(), out, [
            self._built('v7', 'linux/arm', ['libcustomcrypto.a'], 'linux-arm'), self._armv6()])
        inc = os.path.join(out, 'include', 'openssl')
        self.assertEqual(sorted(os.listdir(inc)), ['configuration-linux-arm.h', 'configuration.h', 'evp.h'])
        self.assertNotIn('armv6', read(os.path.join(inc, 'configuration.h')))
        self.assertEqual(readb(os.path.join(out, 'lib', 'linux', 'armv6', 'libicuuc.a')), b'new libicuuc.a')

    def test_assemble_refuses_an_armv6_configuration_of_its_own(self):
        arm = self._built('v7', 'linux/arm', ['libcustomcrypto.a'], 'linux-arm')
        with self.assertRaises(SystemExit) as cm:
            bp.assemble(self._old(), os.path.join(self.tmp, 'a'), [arm, self._armv6(conf='other')])
        self.assertIn('is not the one in configuration-linux-arm.h', str(cm.exception))
        # nor can there be one platform without the other
        with self.assertRaises(SystemExit) as cm:
            bp.assemble(self._old(), os.path.join(self.tmp, 'b'), [self._armv6()])
        self.assertIn('no OpenSSL configuration for linux-armv6', str(cm.exception))

    # --- add -----------------------------------------------------------

    def _release(self):
        """An unpacked release made of a 32-bit ARM and a 32-bit x86 build."""
        out = os.path.join(self.tmp, 'release')
        bp.assemble(self._old(), out, [
            self._built('v7', 'linux/arm', ['libcustomcrypto.a'], 'linux-arm'),
            self._built('lx86', 'linux/x86', ['libcustomcrypto.a', 'libcustomssl.a', 'libcurl.a'], 'linux-x86')])
        return out

    def _files(self, folder):
        return {os.path.relpath(os.path.join(d, n), folder): readb(os.path.join(d, n))
                for d, _, names in os.walk(folder) for n in names}

    def test_add_changes_nothing_but_the_platform_it_adds(self):
        release = self._release()
        before = self._files(release)
        bp.add(release, [self._armv6()])
        after = self._files(release)
        lib = os.path.join('lib', 'linux', 'armv6')
        self.assertEqual({n: d for n, d in after.items() if not n.startswith(lib + os.sep)}, before)
        self.assertEqual(sorted(os.listdir(os.path.join(release, lib))),
                         ['libcurl.a', 'libcustomcrypto.a', 'libicuuc.a'])

    def test_add_refuses_libraries_built_with_other_headers(self):
        release = self._release()
        before = self._files(release)
        for other, said in (({'header': b'OpenSSL 3.6'}, 'other openssl headers'),
                            ({'conf': 'other'}, 'is not the one in configuration-linux-arm.h')):
            with self.assertRaises(SystemExit) as cm:
                bp.add(release, [self._armv6(**other)])
            self.assertIn(said, str(cm.exception))
            self.assertEqual(self._files(release), before)

    # --- ICU -----------------------------------------------------------

    def test_icu_is_built_with_tools_made_for_this_machine_first(self):
        src, work = os.path.join(self.tmp, 'icu'), os.path.join(self.tmp, 'work')
        lib = os.path.join(self.tmp, 'lib')
        os.makedirs(lib)
        write(os.path.join(src, 'source', 'i18n', 'digitlst.cpp'),
              '#if U_USE_STRTOD_L\n#   include <xlocale.h>\n#endif\n')
        ran = []

        def run(cmd, cwd, env=None):
            ran.append((cmd, os.path.basename(cwd), env or {}))
            if cmd[0] == 'make' and os.path.basename(cwd) == 'target':
                for name in bp.ICU_LIBRARIES:
                    write(os.path.join(cwd, 'lib', name), b'built ' + name.encode())
        self.addCleanup(setattr, bp, 'run', bp.run)
        bp.run = run
        bp.build_icu(src, work, lib, 'arm-linux-gnueabihf', {'CC': 'clang-18 -mcpu=arm1176jzf-s'})
        self.assertEqual([where for _, where, _ in ran], ['tools', 'tools', 'target', 'target'])
        (native, _, native_env), (cross, _, cross_env) = ran[0], ran[2]
        self.assertNotIn('CC', native_env)
        self.assertEqual(cross_env['CC'], 'clang-18 -mcpu=arm1176jzf-s')
        self.assertIn('--host=arm-linux-gnueabihf', cross)
        self.assertIn('--with-cross-build=' + os.path.join(work, 'tools'), cross)
        self.assertNotIn('--host=arm-linux-gnueabihf', native)
        # glibc 2.26 and later has no xlocale.h
        self.assertNotIn('xlocale.h', read(os.path.join(src, 'source', 'i18n', 'digitlst.cpp')))
        # what prebuilt/libicu.gyp links: the empty ones are valid archives
        gyp = read(os.path.join(ROOT, 'prebuilt', 'libicu.gyp'))
        self.assertEqual(sorted(os.listdir(lib)), sorted(bp.ICU_LIBRARIES + bp.ICU_EMPTY))
        for name in bp.ICU_LIBRARIES + bp.ICU_EMPTY:
            self.assertIn('-l' + name[3:-2], gyp)
        self.assertEqual(readb(os.path.join(lib, 'libicuuc.a')), b'built libicuuc.a')
        self.assertEqual(readb(os.path.join(lib, 'libicule.a')), b'!<arch>\n')

    def test_an_icu_library_that_was_not_made_is_an_error(self):
        src = os.path.join(self.tmp, 'icu')
        write(os.path.join(src, 'source', 'i18n', 'digitlst.cpp'), '')
        self.addCleanup(setattr, bp, 'run', bp.run)
        bp.run = lambda *args: None
        with self.assertRaises(SystemExit):
            bp.build_icu(src, os.path.join(self.tmp, 'work'), self.tmp, 'arm-linux-gnueabihf', {})

    # --- the workflow --------------------------------------------------

    def test_every_platform_has_a_row_in_the_workflow(self):
        self.assertEqual(sorted(bp.CI_ROWS), sorted(bp.TARGETS))
        self.assertEqual([r['platform'] for r in bp.plan()], list(bp.CI_ROWS))
        for row in bp.plan():
            self.assertRegex(row['os'], r'^(ubuntu|macos|windows)-')
            if 'setup' in row:
                self.assertTrue(os.path.isfile(os.path.join(ROOT, row['setup'])), row['setup'])

    @unittest.skipUnless(os.name == 'posix', 'runs bash')
    def test_the_workflow_finds_what_was_built(self):
        # The download action gives each platform's artifact a folder, but
        # unpacks a single one into built/ itself
        workflow = read(os.path.join(ROOT, '.github', 'workflows', 'prebuilts.yml'))
        step = workflow.split('      - name: Assemble and pack\n', 1)[1].split('      - ', 1)[0]
        script = re.sub('^ {10}', '', step.split('        run: |\n', 1)[1], flags=re.M)
        bin_, log = os.path.join(self.tmp, 'bin'), os.path.join(self.tmp, 'log')
        write(os.path.join(bin_, 'python3'), '#!/bin/sh\necho "$*" >> "$LOG"\n')
        os.chmod(os.path.join(bin_, 'python3'), 0o755)
        for made, platforms, given in (
                (['include/x'], 'linux-armv6', 'add prebuilt {built}'),
                (['built-a/include/x', 'built-b/include/x'], 'a b', 'add prebuilt {built}/built-a {built}/built-b'),
                (['built-a/include/x', 'built-b/include/x'], '',
                 'assemble prebuilt {temp}/prebuilt-new {built}/built-a {built}/built-b')):
            temp = tempfile.mkdtemp(dir=self.tmp)
            for path in made:
                write(os.path.join(temp, 'built', path), '')
            open(log, 'w').close()
            subprocess.run(['bash', '-e', '-c', script], check=True, cwd=temp, stdout=subprocess.DEVNULL,
                           env=dict(os.environ, PATH=bin_ + os.pathsep + os.environ['PATH'], LOG=log,
                                    RUNNER_TEMP=temp, PLATFORMS=platforms))
            self.assertEqual(read(log).splitlines()[0], 'tools/build_prebuilts.py ' +
                             given.format(temp=temp, built=os.path.join(temp, 'built')))

    def test_plan_prints_the_platforms_named(self):
        out = io.StringIO()
        with redirect_stdout(out):
            bp.main(['build_prebuilts.py', 'plan', 'linux-armv6'])
        rows = json.loads(out.getvalue())
        self.assertEqual([r['platform'] for r in rows], ['linux-armv6'])
        self.assertEqual(rows[0]['setup'], 'tools/raspbian_sysroot.py')
        with self.assertRaises(SystemExit):
            bp.plan(['linux-armv6', 'amiga'])

    # --- targets -------------------------------------------------------

    def test_every_target_lands_where_the_gyp_files_link(self):
        gyp = read(os.path.join(ROOT, 'prebuilt', 'libopenssl.gyp'))
        for platform, spec in bp.TARGETS.items():
            names = bp.OUTPUT_NAMES[spec['kind']].values()
            for name in names:
                self.assertIn(name, bp.REPLACED)
            if spec['kind'] == 'win':
                self.assertIn('-llibeay32', gyp)
                self.assertIn('-lssleay32', gyp)
            elif spec['kind'] == 'mac':
                self.assertIn("'lib/mac/libcustomcrypto.a'", gyp)
            else:
                self.assertIn('-lcustomcrypto', gyp)

    def test_every_built_platform_has_a_configuration_to_dispatch_to(self):
        dispatched = {name for _, name in bp.CONFIG_DISPATCH}
        for platform, spec in bp.TARGETS.items():
            if spec['kind'] == 'mac':
                self.assertTrue({'mac-x86_64', 'mac-arm64'} <= dispatched)
            else:
                self.assertIn(bp.SAME_CONFIGURATION.get(platform, platform), dispatched)

    def test_unknown_platform_is_refused(self):
        with self.assertRaises(SystemExit):
            bp.build('amiga', os.path.join(self.tmp, 'o'), os.path.join(self.tmp, 'w'))


if __name__ == '__main__':
    unittest.main()
