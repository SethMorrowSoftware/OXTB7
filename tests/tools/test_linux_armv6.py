"""Tests for the Linux build of the Raspberry Pi 1 and Zero (linux-armv6):
tools/armv6_check.py, which holds its files to what those boards' processor
runs, tools/raspbian_sysroot.py, which makes the system it is built against,
the stubs its engines call the system's libraries through, and the places
that must agree about it.

    python3 -m unittest discover -s tests/tools"""

import base64
import hashlib
import io
import lzma
import os
import platform
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import tempfile
import unittest
from contextlib import redirect_stdout
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))
import armv6_check  # noqa: E402
import build_prebuilts as bp  # noqa: E402
import check_build_output  # noqa: E402
import raspbian_sysroot as rs  # noqa: E402

LINUX = sys.platform.startswith('linux')


def read(*path):
    with open(os.path.join(ROOT, *path), encoding='utf-8') as f:
        return f.read()


def write(path, data=b''):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f:
        f.write(data if isinstance(data, bytes) else data.encode('utf-8'))


class Temp(unittest.TestCase):

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp = self._tmp.name
        self.addCleanup(self._tmp.cleanup)

    def quiet(self, fn, *args, **kwargs):
        """(what fn answers, what it printed)"""
        out = io.StringIO()
        with redirect_stdout(out):
            answer = fn(*args, **kwargs)
        return answer, out.getvalue()


# --- what a file is built for -------------------------------------------------

def uleb128(value):
    out = b''
    while True:
        value, low = value >> 7, value & 0x7f
        out += bytes([low | (0x80 if value else 0)])
        if not value:
            return out


def elf(attributes, machine=40, bits=1, versions=()):
    """An ELF file with these ARM build attributes ([(tag, value)]), or with
    no such section for None, that asks for these versions, a list for each
    library ([['GLIBC_2.4', ...], ...])."""
    body = b''
    for tag, value in attributes or []:
        body += uleb128(tag) + (uleb128(value) if isinstance(value, int) else value.encode() + b'\0')
    body = b'\x01' + struct.pack('<I', len(body) + 5) + body
    body = b'aeabi\0' + body
    # (type, contents, link, info) of each section after the empty first one
    sections = []
    if attributes is not None:
        sections.append((0x70000003, b'A' + struct.pack('<I', len(body) + 4) + body, 0, 0))
    if versions:
        names, asked = b'\0lib.so\0', b''
        for i, wanted in enumerate(versions):
            size = 16 + 16 * len(wanted)
            asked += struct.pack('<HHIII', 1, len(wanted), 1, 16, size if i + 1 < len(versions) else 0)
            for j, version in enumerate(wanted):
                asked += struct.pack('<IHHII', 0, 0, 2, len(names), 16 if j + 1 < len(wanted) else 0)
                names += version.encode() + b'\0'
        sections += [(0x6ffffffe, asked, len(sections) + 2, len(versions)), (3, names, 0, 0)]
    header = (b'\x7fELF' + bytes([bits, 1, 1]) + bytes(9) +
              struct.pack('<HHIIIIIHHHHHH', 3, machine, 1, 0, 0, 52, 0, 52, 32, 0, 40, len(sections) + 1, 0))
    table, contents = bytes(40), b''
    start = 52 + 40 * (len(sections) + 1)
    for kind, data, link, info in sections:
        table += struct.pack('<IIIIIIIIII', 0, kind, 0, 0, start + len(contents), len(data), link, info, 1, 0)
        contents += data
    return header + table + contents


# As readelf -A shows OXTB7's own files: made for an ARM1176, and for the
# ARMv7 processors of the other 32-bit ARM build
ARM1176 = [(5, 'ARM1176JZF-S'), (6, 7), (8, 1), (9, 1), (10, 2), (18, 4), (28, 1), (34, 1), (68, 1)]
ARMV7 = [(5, '7-A'), (6, 10), (7, ord('A')), (8, 1), (9, 2), (10, 4), (28, 1), (34, 1), (68, 1)]


def archive(files):
    """A static library as GNU ar writes it, long names in a table."""
    names, body = b'', b''
    for name, data in files:
        if len(name) > 15:
            stored = '/%d' % len(names)
            names += name.encode() + b'/\n'
        else:
            stored = name + '/'
        body += ('%-16s%-12s%-6s%-6s%-8s%-10d`\n' % (stored, 0, 0, 0, 644, len(data))).encode()
        body += data + b'\n' * (len(data) % 2)
    table = ('%-48s%-10d`\n' % ('//', len(names))).encode() + names + b'\n' * (len(names) % 2)
    symbols = ('%-48s%-10d`\n' % ('/', 4)).encode() + bytes(4)
    return b'!<arch>\n' + symbols + table + body


class ProcessorCheckTest(Temp):

    def test_what_the_raspberry_pi_zero_runs(self):
        self.assertEqual(armv6_check.needs(elf(ARM1176)), [])
        # plain ARMv6, and ARMv6K, whose number is higher than ARMv6T2's
        for arch in (6, 9):
            self.assertEqual(armv6_check.needs(elf([(6, arch), (9, 1), (10, 2)])), [])

    def test_what_it_does_not_run(self):
        self.assertEqual(armv6_check.needs(elf(ARMV7)), ['ARMv7', 'Thumb-2', 'VFPv3-D16'])
        for more, said in (((6, 8), 'ARMv6T2'), ((6, 14), 'ARMv8 or later'), ((9, 2), 'Thumb-2'),
                           ((10, 3), 'VFPv3'), ((10, 7), 'ARMv8 floating point'), ((12, 1), 'NEON'),
                           ((42, 1), 'the multiprocessing extension'), ((44, 2), 'divide instructions')):
            asked = [(t, v) for t, v in ARM1176 if t != more[0]] + [more]
            self.assertEqual(armv6_check.needs(elf(asked)), [said])

    def test_what_starts_on_raspbian_9(self):
        old = [['GLIBC_2.4', 'GLIBC_2.17', 'GLIBC_2.24', 'GCC_3.5'], ['GLIBCXX_3.4', 'GLIBCXX_3.4.22', 'CXXABI_1.3.10']]
        self.assertEqual(armv6_check.versions(elf(ARM1176, versions=old)), sorted(old[0] + old[1]))
        self.assertEqual(armv6_check.needs(elf(ARM1176, versions=old)), [])
        # another library's versions are its own
        self.assertEqual(armv6_check.needs(elf(ARM1176, versions=[['OPENSSL_3.5', 'LIBXML2_2.99']])), [])
        for new in ('GLIBC_2.25', 'GLIBC_2.38', 'GLIBC_3.0', 'GLIBC_PRIVATE', 'GLIBCXX_3.4.23', 'CXXABI_1.3.11', 'GCC_7.0.0'):
            self.assertEqual(armv6_check.needs(elf(ARM1176, versions=[['GLIBC_2.4'], ['GLIBC_2.7', new]])), [new])

    def test_attributes_with_text_are_read_past(self):
        # a tag above 32 holds text when it is odd, and Tag_compatibility
        # both a number and text
        found = armv6_check.attributes(elf([(67, '2.09'), (32, 1), (4, 'x'), (6, 7), (300, 5), (12, 1)]))
        self.assertEqual((found[67], found[6], found[300], found[12]), ('2.09', 7, 5, 1))

    def test_a_file_that_does_not_say_or_is_of_another_machine(self):
        self.assertEqual(armv6_check.needs(elf(None)), ['a processor it does not name'])
        for other in (elf([], machine=62, bits=2), elf([], machine=183, bits=2), elf([], machine=3)):
            self.assertEqual(armv6_check.needs(other), ['a processor that is not 32-bit ARM'])

    def test_a_static_librarys_files_are_each_read(self):
        path = os.path.join(self.tmp, 'libx.a')
        # (a member of odd length: the next begins at an even place)
        write(path, archive([('good.o', elf(ARM1176) + b'x'), ('notes', b'text'),
                             ('a-much-longer-name-than-sixteen.o', elf(ARMV7))]))
        self.assertEqual(armv6_check.problems(path),
                         ['%s(a-much-longer-name-than-sixteen.o) needs ARMv7, Thumb-2, VFPv3-D16' % path])
        write(path, b'!<arch>\n')
        self.assertEqual(armv6_check.problems(path), [])

    def test_folders_and_other_files(self):
        folder = os.path.join(self.tmp, 'd')
        write(os.path.join(folder, 'engine'), elf(ARM1176))
        write(os.path.join(folder, 'notes.txt'), b'\x7fE')
        self.assertEqual(self.quiet(armv6_check.check, [folder]), (True, ''))
        write(os.path.join(folder, 'sub', 'lib.so'), elf(ARMV7))
        ok, said = self.quiet(armv6_check.check, [folder])
        self.assertFalse(ok)
        self.assertIn(os.path.join('sub', 'lib.so') + ' needs ARMv7', said)
        self.assertNotIn('engine', said)

    def test_the_build_output_of_armv6_is_held_to_it_and_no_other(self):
        for name, status in (('linux-armv6-bin', 1), ('linux-arm-bin', 0)):
            folder = os.path.join(self.tmp, name)
            files = check_build_output.expected_files(folder)
            for f in files:
                write(os.path.join(folder, f), elf(ARM1176))
            self.assertEqual(self.quiet(check_build_output.main, ['check', folder])[0], 0)
            write(os.path.join(folder, files[-1]), elf(ARMV7))
            got, said = self.quiet(check_build_output.main, ['check', folder])
            self.assertEqual(got, status, said)
            self.assertEqual('needs ARMv7' in said, bool(status))

    @unittest.skipUnless(LINUX and shutil.which('clang-18'), 'needs clang-18')
    def test_what_the_builds_own_flags_make(self):
        source = os.path.join(self.tmp, 'a.c')
        write(source, 'double f(double x, int y) { return x * y; }\n')
        flags = [f for f in bp.ARMV6 if not f.startswith('--sysroot')]
        for extra, want in (([], []), (['-mcpu=cortex-a7', '-mfpu=vfpv3-d16', '-mthumb'],
                                       ['ARMv7', 'Thumb-2', 'VFPv3-D16'])):
            out = os.path.join(self.tmp, 'a.o')
            subprocess.run(['clang-18'] + flags + extra + ['-c', source, '-o', out], check=True)
            with open(out, 'rb') as f:
                self.assertTrue(set(want) <= set(armv6_check.needs(f.read())))
            self.assertEqual(armv6_check.problems(out) == [], not want)


# --- the sysroot ----------------------------------------------------------------

RELEASE = '''Origin: Raspbian
Suite: oldstable
Codename: bullseye
MD5Sum:
 %s 12 main/binary-armhf/Packages.xz
SHA256:
 %s 12 main/binary-armhf/Packages.gz
 %s 12 main/binary-armhf/Packages.xz
SHA512:
 %s 12 main/binary-armhf/Packages.xz
''' % ('a' * 32, 'b' * 64, 'c' * 64, 'd' * 128)


def entry(name, depends='', version='1', provides='', more=''):
    return ('Package: %s\nVersion: %s\nArchitecture: armhf\n%s%s%sFilename: pool/%s.deb\nSize: 10\nSHA256: %s\n'
            % (name, version, 'Depends: %s\n' % depends if depends else '',
               'Provides: %s\n' % provides if provides else '', more, name, 'e' * 64))


class IndexTest(Temp):

    def test_the_sum_is_the_sha_256_of_the_very_file(self):
        self.assertEqual(rs.release_sum(RELEASE, 'main/binary-armhf/Packages.xz'), 'c' * 64)
        with self.assertRaises(SystemExit):
            rs.release_sum(RELEASE, 'main/binary-arm64/Packages.xz')
        self.assertEqual(rs.release_field(RELEASE, 'Codename'), 'bullseye')
        self.assertEqual(rs.release_field(RELEASE, 'Label'), '')

    def test_packages_and_what_they_depend_on(self):
        index = rs.packages('\n'.join([
            entry('libgtk2.0-0', 'libglib2.0-0 (>= 2.37.3), libx11-6 | libx11-data, shared-mime-info'),
            entry('libglib2.0-0', 'libc6:any (>= 2.28)'), entry('libx11-6', 'libc6, libgtk2.0-0'),
            entry('libc6', more='Pre-Depends: libgcc-s1 [armhf]\n'), entry('libgcc-s1'), entry('libx11-dev', 'nothing-here'),
            'Package: no-file\nVersion: 1\n']))
        self.assertNotIn('no-file', index)
        self.assertEqual(rs.depends(index['libgtk2.0-0']),
                         [['libglib2.0-0'], ['libx11-6', 'libx11-data'], ['shared-mime-info']])
        # each once, a circle ends, what SKIP names is not followed, and one
        # wanted alone comes without what it needs
        self.assertEqual(rs.resolve(index, ['libgtk2.0-0'], ['libx11-dev', 'libc6']),
                         ['libgtk2.0-0', 'libglib2.0-0', 'libx11-6', 'libc6', 'libgcc-s1', 'libx11-dev'])

    def test_a_package_the_archive_lacks_is_an_error(self):
        index = rs.packages(entry('a', 'b | c'))
        for names, alone, said in ((['a'], [], 'a needs b or c'), (['z'], [], 'z'), ([], ['y'], 'no package y')):
            with self.assertRaises(SystemExit) as cm:
                rs.resolve(index, names, alone)
            self.assertIn(said, str(cm.exception))

    def test_debian_13s_names_and_packages_that_stand_for_another(self):
        index = rs.packages('\n'.join([entry('libgtk2.0-0t64', 'libglib2.0-0t64'), entry('libglib2.0-0t64'),
                                       entry('libgcc1-new', provides='other, libgcc1 (= 1:12)')]))
        self.assertEqual(rs.resolve(index, ['libgtk2.0-0', 'libgcc1']),
                         ['libgtk2.0-0t64', 'libgcc1-new', 'libglib2.0-0t64'])

    @unittest.skipUnless(shutil.which('dpkg'), 'needs dpkg')
    def test_the_newest_of_two_versions(self):
        for versions in (('2.31-13+rpi1', '2.31-9'), ('2.31-9', '2.31-13+rpi1')):
            index = rs.packages('\n'.join(entry('libc6', version=v) for v in versions))
            self.assertEqual(index['libc6']['Version'], '2.31-13+rpi1')


class SignatureTest(Temp):

    def test_the_key_file_is_the_archives_key(self):
        with open(rs.KEY_FILE, encoding='ascii') as f:
            key = rs.dearmor(f.read())
        # an OpenPGP v4 fingerprint is the SHA-1 of the public key packet
        self.assertIn(key[0], (0x98, 0x99))
        width = 1 if key[0] == 0x98 else 2
        length = int.from_bytes(key[1:1 + width], 'big')
        packet = key[1 + width:1 + width + length]
        self.assertEqual(hashlib.sha1(b'\x99' + length.to_bytes(2, 'big') + packet).hexdigest().upper(), rs.KEY)

    def test_dearmor(self):
        body = base64.encodebytes(bytes(range(200))).decode()
        for text in ('%s\n\n%s=abcd\n%s\n', '%s\nVersion: GnuPG v1\nComment: x\n\n%s=abcd\n%s\n'):
            armoured = text % ('-----BEGIN PGP PUBLIC KEY BLOCK-----', body, '-----END PGP PUBLIC KEY BLOCK-----')
            self.assertEqual(rs.dearmor(armoured), bytes(range(200)))
            self.assertEqual(rs.dearmor(armoured.replace('\n', '\r\n')), bytes(range(200)))

    def gpg(self, *args, **kwargs):
        return subprocess.run(['gpg', '--homedir', self.home, '--batch', '--quiet', '--no-tty'] + list(args),
                              check=True, capture_output=True, **kwargs).stdout

    @unittest.skipUnless(LINUX and shutil.which('gpg') and shutil.which('gpgv'), 'needs gpg and gpgv')
    def test_only_the_archives_key_is_believed_and_only_what_it_signed(self):
        # (a short path: the agent's socket is in there)
        self.home = tempfile.mkdtemp(prefix='k')
        self.addCleanup(shutil.rmtree, self.home, ignore_errors=True)
        self.addCleanup(subprocess.run, ['gpgconf', '--homedir', self.home, '--kill', 'all'], capture_output=True)
        keys = []
        for name in ('archive', 'someone-else'):
            self.gpg('--passphrase', '', '--quick-generate-key', name, 'ed25519', 'sign', 'never')
            listed = self.gpg('--with-colons', '--list-keys', name).decode()
            keys.append(re.search(r'^fpr:+([0-9A-F]{40}):', listed, re.M).group(1))
        key_file = os.path.join(self.tmp, 'key.asc')
        write(key_file, self.gpg('--armor', '--export', keys[0], keys[1]))
        signed = os.path.join(self.tmp, 'InRelease')
        for signer in keys:
            write(signed, self.gpg('--passphrase', '', '--local-user', signer, '--clear-sign', input=RELEASE.encode()))
            if signer == keys[0]:
                self.assertEqual(rs.verified(signed, self.tmp, key_file, keys[0]), RELEASE)
                with open(signed, 'rb') as f:
                    good = f.read()
                # lines before the signed text are not part of it
                write(signed, b'Codename: evil\n' + good)
                self.assertEqual(rs.verified(signed, self.tmp, key_file, keys[0]), RELEASE)
                write(signed, good.replace(b'bullseye', b'bullseyf'))
            with self.assertRaises(SystemExit) as cm:
                rs.verified(signed, self.tmp, key_file, keys[0])
            self.assertIn('not signed by the Raspbian archive key', str(cm.exception))


class FolderTest(Temp):

    def test_links_stay_inside_and_lead_to_the_sysroots_own_files(self):
        lib = 'usr/lib/arm-linux-gnueabihf/'
        self.assertEqual(rs.link_text(lib + 'libz.so', 'libz.so.1'), 'libz.so.1')
        self.assertEqual(rs.link_text('lib/ld-linux-armhf.so.3', 'arm-linux-gnueabihf/ld-2.31.so'),
                         'arm-linux-gnueabihf/ld-2.31.so')
        self.assertEqual(rs.link_text('etc/fonts/conf.d/x', '/usr/share/fontconfig/x'),
                         '../../../usr/share/fontconfig/x')
        # /lib is /usr/lib, one folder deeper
        self.assertEqual(rs.link_text(lib + 'libm.so', '/lib/arm-linux-gnueabihf/libm.so.6'), 'libm.so.6')
        self.assertEqual(rs.link_text('lib/arm-linux-gnueabihf/x', '../../usr/share/x'), '../../share/x')
        self.assertEqual(rs.link_text('lib/arm-linux-gnueabihf/x', '../../usr/lib/y'), '../y')
        for target in ('../../../../etc/passwd', '/../etc/passwd'):
            with self.assertRaises(SystemExit):
                rs.link_text(lib + 'x', target)

    def tar(self, *members):
        """An open package: (name, bytes) files, (name, 'text') symbolic links
        and (name, ('text',)) hard links"""
        out = io.BytesIO()
        with tarfile.open(fileobj=out, mode='w') as tar:
            for name, what in members:
                info = tarfile.TarInfo('./' + name)
                if isinstance(what, bytes):
                    info.size, info.mode = len(what), 0o4755
                    tar.addfile(info, io.BytesIO(what))
                else:
                    info.type = tarfile.SYMTYPE if isinstance(what, str) else tarfile.LNKTYPE
                    info.linkname = what if isinstance(what, str) else './' + what[0]
                    tar.addfile(info)
        out.seek(0)
        return tarfile.open(fileobj=out)

    @unittest.skipUnless(os.name == 'posix', 'needs links and file modes')
    def test_only_the_files_a_build_or_an_engine_reads_are_kept(self):
        with self.tar(('usr/include/stdio.h', b'c'), ('usr/bin/gdb', b'x'), ('usr/share/doc/x', b'x'),
                      ('usr/library', b'x'), ('etc/passwd', b'x'), ('etc/fonts/fonts.conf', b'f'),
                      ('lib/arm-linux-gnueabihf/libc.so.6', b'elf'), ('usr/lib/libc.so', '/lib/arm-linux-gnueabihf/libc.so.6'),
                      ('usr/lib/same', ('lib/arm-linux-gnueabihf/libc.so.6',))) as tar:
            rs.unpack(tar, self.tmp)
        found = sorted(os.path.relpath(os.path.join(d, n), self.tmp) for d, _, names in os.walk(self.tmp) for n in names)
        self.assertEqual(found, ['etc/fonts/fonts.conf', 'usr/include/stdio.h', 'usr/lib/arm-linux-gnueabihf/libc.so.6',
                                 'usr/lib/libc.so', 'usr/lib/same'])
        self.assertEqual(os.readlink(os.path.join(self.tmp, 'usr/lib/libc.so')), 'arm-linux-gnueabihf/libc.so.6')
        self.assertTrue(os.path.samefile(os.path.join(self.tmp, 'usr/lib/libc.so'), os.path.join(self.tmp, 'usr/lib/same')))
        # nobody's set-uid bit
        self.assertEqual(os.stat(os.path.join(self.tmp, 'usr/include/stdio.h')).st_mode & 0o7777, 0o755)

    def test_a_package_cannot_write_outside_the_folder(self):
        dest = os.path.join(self.tmp, 'dest')
        for name in ('../out', '/../../out', 'usr/lib/../../../out'):
            with self.tar((name, b'x')) as tar:
                rs.unpack(tar, dest)
        self.assertEqual(os.listdir(self.tmp), [])
        with self.tar(('usr/lib/x', '../../../../out')) as tar:
            with self.assertRaises(SystemExit):
                rs.unpack(tar, dest)

    @unittest.skipUnless(os.name == 'posix', 'needs links')
    def test_what_no_package_holds(self):
        # lib is usr/lib; the loader's cache must not be this machine's
        write(os.path.join(self.tmp, 'etc', 'x'))
        rs.finish(self.tmp)
        self.assertEqual(os.readlink(os.path.join(self.tmp, 'lib')), 'usr/lib')
        self.assertEqual(os.path.getsize(os.path.join(self.tmp, 'etc', 'ld.so.cache')), 0)

    @unittest.skipUnless(os.name == 'posix', 'needs links')
    def test_fontconfigs_settings_are_named_one_by_one(self):
        # Raspberry Pi OS 11's fontconfig cannot list their folder under
        # qemu-user, and then Helvetica is not Liberation Sans
        fonts = os.path.join(self.tmp, 'etc', 'fonts')
        write(os.path.join(fonts, 'fonts.conf'),
              '<fontconfig>\n\t<dir>~/.fonts</dir>\n\t<include ignore_missing="yes">conf.d</include>\n</fontconfig>\n')
        for name in ('60-latin.conf', '30-metric-aliases.conf', 'README', '50-user.conf.bak'):
            write(os.path.join(fonts, 'conf.d', name))
        rs.finish(self.tmp)
        self.assertEqual(read(fonts, 'fonts.conf'),
                         '<fontconfig>\n\t<dir>~/.fonts</dir>\n'
                         '\t<include ignore_missing="yes">conf.d/30-metric-aliases.conf</include>\n'
                         '\t<include ignore_missing="yes">conf.d/60-latin.conf</include>\n</fontconfig>\n')
        # a release that says it another way is not passed over
        write(os.path.join(fonts, 'fonts.conf'), '<fontconfig/>\n')
        with self.assertRaises(SystemExit) as cm:
            rs.name_font_settings(fonts)
        self.assertIn('does not say', str(cm.exception))


class Response(io.BytesIO):
    def __enter__(self):
        return self

    def __exit__(self, *a):
        self.close()


@unittest.skipUnless(LINUX and shutil.which('dpkg-deb'), 'needs dpkg-deb')
class MakeTest(Temp):
    """The whole of it, with an archive of two packages."""

    MIRRORS = ('http://first/raspbian', 'http://second/raspbian')

    def setUp(self):
        super().setUp()
        self.dest = os.path.join(self.tmp, 'sysroot')
        self.files, self.asked = {}, []
        index = [self.deb('libgtk2.0-0', {'usr/lib/libgtk.so.0': 'gtk'}, 'libc6'), self.deb('libc6', {'lib/libc.so.6': 'c'}),
                 self.deb('libc6-dev', {'usr/include/stdio.h': 'io', 'usr/bin/x': 'x'}, 'libc6')]
        packed = lzma.compress('\n'.join(index).encode())
        release = RELEASE.replace('c' * 64, hashlib.sha256(packed).hexdigest())
        self.serve('dists/bullseye/InRelease', release.encode())
        self.serve('dists/bullseye/main/binary-armhf/Packages.xz', packed)
        for name, value in (('SUITE', 'bullseye'), ('RUN', ['libgtk2.0-0']), ('BUILD', ['libc6-dev']),
                            ('BUILD_ALONE', []), ('CHECKS_RUN', ['lib/libc.so.6']),
                            ('CHECKS_BUILD', ['usr/include/stdio.h']),
                            # the signature has its own test
                            ('verified', lambda path, work: read(path))):
            patch = mock.patch.object(rs, name, value)
            patch.start()
            self.addCleanup(patch.stop)

    def serve(self, path, data, mirrors=MIRRORS):
        for mirror in mirrors:
            self.files[mirror + '/' + path] = data

    def urlopen(self, url, timeout=None):
        self.asked.append(url)
        if url not in self.files:
            raise OSError('404')
        return Response(self.files[url])

    def deb(self, name, files, depends=''):
        folder = os.path.join(self.tmp, 'src', name)
        control = 'Package: %s\nVersion: 1.0\nArchitecture: armhf\nMaintainer: x <x@example.org>\nDescription: x\n' % name
        write(os.path.join(folder, 'DEBIAN', 'control'), control + ('Depends: %s\n' % depends if depends else ''))
        for path, text in files.items():
            write(os.path.join(folder, path), text)
        out = os.path.join(self.tmp, name + '.deb')
        subprocess.run(['dpkg-deb', '--root-owner-group', '--build', folder, out], check=True, capture_output=True)
        with open(out, 'rb') as f:
            data = f.read()
        self.serve('pool/%s.deb' % name, data)
        return entry(name, depends).replace('e' * 64, hashlib.sha256(data).hexdigest())

    def make(self, **kwargs):
        return self.quiet(rs.make, self.dest, mirrors=self.MIRRORS, urlopen=self.urlopen, **kwargs)[1]

    def test_it_is_made_once(self):
        self.make()
        found = sorted(os.path.relpath(os.path.join(d, n), self.dest) for d, _, names in os.walk(self.dest) for n in names)
        self.assertEqual(found, [rs.MARKER, 'etc/ld.so.cache', 'usr/include/stdio.h', 'usr/lib/libc.so.6', 'usr/lib/libgtk.so.0'])
        marker = read(self.dest, rs.MARKER).splitlines()
        self.assertEqual(marker, ['suite bullseye: libgtk2.0-0 libc6-dev; ', 'libgtk2.0-0 1', 'libc6-dev 1', 'libc6 1'])
        self.assertTrue(all(url.startswith(self.MIRRORS[0]) for url in self.asked))
        self.asked.clear()
        self.assertIn('already made', self.make())
        self.assertEqual(self.asked, [])
        # another list of packages makes it again
        with mock.patch.object(rs, 'BUILD', []), mock.patch.object(rs, 'CHECKS_BUILD', []):
            self.make()
        self.assertFalse(os.path.exists(os.path.join(self.dest, 'usr', 'include')))

    def test_a_mirror_without_the_right_file_is_passed_over(self):
        good = self.files[self.MIRRORS[1] + '/pool/libc6.deb']
        del self.files[self.MIRRORS[0] + '/pool/libgtk2.0-0.deb']
        self.serve('pool/libc6.deb', good + b'changed', self.MIRRORS[:1])
        said = self.make()
        self.assertIn('/pool/libc6.deb: not the file the index lists', said)
        self.assertEqual(read(self.dest, 'lib', 'libc.so.6'), 'c')
        # and when no mirror has it nothing is said to be ready
        shutil.rmtree(self.dest)
        self.serve('pool/libc6.deb', good + b'changed')
        with self.assertRaises(SystemExit) as cm:
            self.make()
        self.assertIn('no mirror has the right pool/libc6.deb', str(cm.exception))
        # that folder is known to be half made: the next run makes it anew
        self.serve('pool/libc6.deb', good)
        self.assertIn('ready', self.make())

    def test_a_folder_it_did_not_make_is_left_alone(self):
        write(os.path.join(self.dest, 'mine.txt'), 'mine')
        with self.assertRaises(SystemExit):
            self.make()
        self.assertEqual(read(self.dest, 'mine.txt'), 'mine')
        self.assertEqual(self.asked, [])

    def test_another_release_has_only_what_an_engine_loads(self):
        for path in ('InRelease', 'main/binary-armhf/Packages.xz'):
            self.serve('dists/trixie/' + path, self.files[self.MIRRORS[0] + '/dists/bullseye/' + path])
        # an index of the wrong release is refused, whoever signed it
        with self.assertRaises(SystemExit) as cm:
            self.make(suite='trixie')
        self.assertIn('is of bullseye, not trixie', str(cm.exception))
        release = self.files[self.MIRRORS[0] + '/dists/trixie/InRelease']
        self.serve('dists/trixie/InRelease', release.replace(b'bullseye', b'trixie'))
        self.make(suite='trixie')
        self.assertTrue(os.path.isfile(os.path.join(self.dest, 'usr', 'lib', 'libgtk.so.0')))
        self.assertFalse(os.path.exists(os.path.join(self.dest, 'usr', 'include')))

    def test_what_is_missing_is_named(self):
        with mock.patch.object(rs, 'CHECKS_RUN', ['lib/ld-linux-armhf.so.3']):
            with self.assertRaises(SystemExit) as cm:
                self.make()
        self.assertIn('lib/ld-linux-armhf.so.3', str(cm.exception))


# --- the stubs (util/weak_stub_maker.pl) ----------------------------------------

# A function whose second argument the list calls 64 bits, as it does GLX's
# window numbers, and one whose second argument it leaves out, as it does
# gdk_gc_set_exposures's
STUBS = '''demo libdemo.so
	demo_draw: (pointer, integer64, pointer) -> (integer)
	demo_set: (pointer) -> (integer)
'''

STUB_CALLER = '''
typedef int (*draw_t)(void *, unsigned long, void *, int, double);
typedef int (*set_t)(void *, int);
extern draw_t demo_draw_ptr;
extern set_t demo_set_ptr;
int demo_draw(void *, unsigned long, void *, int, double);
int demo_set(void *, int);

static int draw(void *a, unsigned long window, void *b, int n, double x)
{
    return a == (void *)1 && window == 0x1200007 && b == (void *)3 && n == 4 && x == 5.5 ? 7 : 0;
}

static int set(void *a, int on)
{
    return a == (void *)1 && on == 0 ? 7 : 0;
}

void _start(void)
{
    demo_draw_ptr = draw;
    demo_set_ptr = set;
    register int status __asm__("r0") = demo_draw((void *)1, 0x1200007, (void *)3, 4, 5.5) == 7
                                        && demo_set((void *)1, 0) == 7 ? 0 : 1;
    register int exit __asm__("r7") = 1;
    __asm__("svc 0" : : "r"(status), "r"(exit));
    __builtin_unreachable();
}
'''


@unittest.skipUnless(shutil.which('perl'), 'needs perl')
class StubTest(Temp):

    def stubs(self, path):
        """What the engine's build makes of a .stubs file"""
        out = os.path.join(self.tmp, 'stubs.cpp')
        subprocess.check_call(['perl', os.path.join(ROOT, 'util', 'weak_stub_maker.pl'), path, out])
        with open(out, encoding='utf-8') as f:
            return f.read()

    JUMP = re.compile(r'^#if defined\(__arm__\) && !defined\(__thumb__\) && __ARM_ARCH < 7\n'
                      r'#define STUB_JUMP\(m_pointer\) (?:.*\\\n)+.*\n#endif\n', re.M)
    STUB = re.compile(r'^#ifdef STUB_JUMP\n'
                      r'STUB_VISIBILITY __attribute__\(\(naked\)\) (.*)\n\{\n  STUB_JUMP\((\w+)_ptr\);\n\}\n'
                      r'#else\n'
                      r'STUB_VISIBILITY (.*)\n\{\n  (?:return )?(\w+)_ptr\(.*\);\n\}\n'
                      r'#endif\n', re.M)

    def test_each_is_a_jump_there_and_the_call_it_was_elsewhere(self):
        for path in (('engine', 'src', 'linux.stubs'), ('thirdparty', 'libopenssl', 'ssl.stubs')):
            entries = [line for line in read(*path).splitlines()
                       if line.startswith('\t') and line.strip() and line.strip()[0] not in '#@']
            text = self.stubs(os.path.join(ROOT, *path))
            self.assertEqual(len(self.JUMP.findall(text)), 1)
            stubs = self.STUB.findall(text)
            self.assertEqual(len(stubs), len(entries), path)
            for jump, to, call, function in stubs:
                self.assertEqual((jump, to), (call, function))
                self.assertIn(function + '(', jump)
            self.assertEqual(text.count('STUB_VISIBILITY ') - text.count('#define STUB_VISIBILITY '), 2 * len(stubs))

    @unittest.skipUnless(LINUX and all(shutil.which(tool) for tool in
                                       ('clang-18', 'arm-linux-gnueabihf-ld', 'qemu-arm-static')),
                         'needs clang-18, binutils-arm-linux-gnueabihf and qemu-user-static')
    def test_one_passes_on_what_its_list_has_wrong(self):
        place = lambda name: os.path.join(self.tmp, name)  # noqa: E731
        write(place('demo.stubs'), STUBS)
        text = self.stubs(place('demo.stubs'))
        write(place('demo.cpp'),
              '#include <stddef.h>\n#define STUB_VISIBILITY __attribute__((visibility("hidden")))\n'
              + self.JUMP.search(text).group(0) + 'extern "C" {\n'
              + ''.join(re.findall(r'^typedef .*\*demo_.*\ndemo_.*\n', text, re.M))
              + ''.join(m.group(0) for m in self.STUB.finditer(text)) + '}\n')
        write(place('caller.c'), STUB_CALLER)
        flags = [f for f in bp.ARMV6 if not f.startswith(('--sysroot', '-fstack-protector'))]
        for source in ('demo.cpp', 'caller.c'):
            subprocess.run(['clang-18'] + flags + ['-O3', '-ffreestanding', '-fno-exceptions', '-fno-unwind-tables',
                                                   '-c', place(source), '-o', place(source + '.o')], check=True)
        subprocess.run(['arm-linux-gnueabihf-ld', '-o', place('demo'), place('caller.c.o'), place('demo.cpp.o')],
                       check=True)
        self.assertEqual(armv6_check.problems(place('demo')), [])
        ran = subprocess.run(['qemu-arm-static', '-cpu', 'arm1176', place('demo')])
        self.assertEqual(ran.returncode, 0)

    def test_opengl_is_left_alone(self):
        # its driver takes more memory than those boards have to spare, and
        # where there is none Mesa draws with the processor
        text = read('engine', 'src', 'lnxglx.cpp')
        self.assertRegex(text, r'\n#if [^\n]*&& !\(defined\(__arm__\) && __ARM_ARCH < 7\)\n#define MCLINUX_USE_GLX 1\n')


# --- starting on a system from 2017 --------------------------------------------------

# Calls each of the functions tools/armv6_glibc.c stands in for, and prints
# what the mathematical ones answer
OLD_CALLER = '''
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

int main(int count, char **names)
{
    double x = count + 0.5;
    printf("%a %a %a %a %a %a\\n", exp(x), exp2(x), log(x), pow(x, x), (double)expf(x), (double)powf(x, x));
    errno = 0;
    printf("%d", isinf(exp(x * 1000)) && errno == ERANGE);
    errno = 0;
    printf("%d", isnan(log(-x)) && errno == EDOM);
    printf("%d", isinf(pow(x - x, -1)) != 0);

    int file = open(names[0], O_RDONLY), copy = fcntl(file, F_DUPFD, 100);
    printf("%d", copy >= 100 && fcntl(copy, F_SETFD, FD_CLOEXEC) == 0 && fcntl(copy, F_GETFD) == FD_CLOEXEC);
    struct flock64 lock;
    memset(&lock, 0, sizeof lock);
    lock.l_type = F_RDLCK;
    lock.l_start = 1LL << 33;
    printf("%d", fcntl64(copy, F_SETLK64, &lock) == 0 && fcntl64(copy, F_GETLK64, &lock) == 0 && lock.l_type == F_UNLCK);

    unsigned char secret[300] = {0}, zeros[300] = {0};
    printf("%d", getentropy(secret, 256) == 0 && memcmp(secret, zeros, 256) != 0 && memcmp(secret + 256, zeros, 44) == 0);
    errno = 0;
    printf("%d", getentropy(secret, 257) == -1 && errno == EIO);
    explicit_bzero(secret, 256);
    printf("%d\\n", memcmp(secret, zeros, 300) == 0);
    return 0;
}
'''


class OldSystemTest(Temp):

    @unittest.skipUnless(LINUX and platform.machine() == 'x86_64' and platform.libc_ver()[0] == 'glibc'
                         and shutil.which('gcc') and shutil.which('nm'), 'needs gcc on x86_64 Linux')
    def test_what_stands_in_for_newer_functions_does_what_they_do(self):
        # on this machine, whose glibc keeps the old versions as well
        place = lambda name: os.path.join(self.tmp, name)  # noqa: E731
        write(place('caller.c'), OLD_CALLER)
        subprocess.run(['gcc', '-O2', '-fno-builtin', '-c', place('caller.c'), '-o', place('caller.o')], check=True)
        subprocess.run(['gcc', '-O2', '-Wall', '-Werror', '-DFIRST_GLIBC="GLIBC_2.2.5"', '-c',
                        os.path.join(ROOT, 'tools', 'armv6_glibc.c'), '-o', place('glibc.o')], check=True)
        symbols = subprocess.run(['nm', place('glibc.o')], check=True, capture_output=True, text=True).stdout
        wrapped = re.findall(r' T __wrap_(\w+)', symbols)
        self.assertEqual(sorted(wrapped), ['exp', 'exp2', 'expf', 'explicit_bzero', 'fcntl', 'fcntl64',
                                           'getentropy', 'log', 'pow', 'powf'])
        said = []
        for wraps in ([], ['-Wl,--wrap=' + f for f in wrapped]):
            subprocess.run(['gcc', '-o', place('caller'), place('caller.o'), place('glibc.o')] + wraps + ['-lm'], check=True)
            said.append(subprocess.run([place('caller')], check=True, capture_output=True, text=True).stdout)
            asked = subprocess.run(['nm', '-D', place('caller')], check=True, capture_output=True, text=True).stdout
            newer = [int(v) for v in re.findall(r'@GLIBC_2\.(\d+)', asked)]
            if wraps:
                self.assertNotRegex(asked, r' U (getentropy|explicit_bzero|fcntl64)\b')
                self.assertNotRegex(asked, r' U (exp2?f?|log|powf?|fcntl)@GLIBC_2\.2\d')
            else:
                self.assertIn(29, newer)
        self.assertEqual(said[0].splitlines()[1], '11111111')
        self.assertEqual(said[1], said[0])

    def test_the_build_links_them_into_every_file(self):
        script = read('tools', 'build-linux.sh')
        self.assertIn('-fPIC -fvisibility=hidden -c tools/armv6_glibc.c -o "$GLIBC"\n', script)
        self.assertRegex(script, r'export LDFLAGS="\$PI [^"\n]*\$GLIBC \$WRAP ')


# --- the places that must agree ---------------------------------------------------

class AgreementTest(unittest.TestCase):

    def test_the_engine_and_its_libraries_are_built_for_the_same_processor(self):
        script = read('tools', 'build-linux.sh')
        flags = re.search(r'^    PI="(.*)"$', script, re.M).group(1)
        flags = flags.replace('$T', 'arm-linux-gnueabihf').replace('$SYSROOT', '{raspbian_sysroot}').split()
        self.assertEqual([f for f in bp.ARMV6 if f != '-fstack-protector-strong'], flags)
        self.assertIn('-mcpu=arm1176jzf-s', flags)
        # one compiler for both, and as many hardening flags
        self.assertIn('CC:-clang-18}', script)
        self.assertIn('CC=clang-18', bp.TARGETS['linux-armv6']['arches'][0][1])
        self.assertIn('CFLAGS="$PI -fstack-protector-strong', script)

    def test_both_look_for_the_sysroot_where_the_tool_makes_it(self):
        self.assertIn('${RASPBIAN_SYSROOT:-$ROOT/prebuilt/raspbian-sysroot}', read('tools', 'build-linux.sh'))
        self.assertEqual(bp.cross_paths({})['raspbian_sysroot'], rs.DEFAULT_DEST)
        self.assertEqual(bp.cross_paths({'RASPBIAN_SYSROOT': '/pi'})['raspbian_sysroot'], '/pi')
        self.assertIn('\nprebuilt/raspbian-sysroot/\n', read('.gitignore'))

    @unittest.skipUnless(LINUX and shutil.which('bash'), 'needs bash')
    def test_config_sh_knows_the_platform_and_guesses_it_on_the_board(self):
        script = read('config.sh')
        guess = re.search(r'^guess_platform \(\) \{\n.*?^\}\n|^guess_platform\s*\(\)\s*\{.*?^\}\n', script, re.M | re.S).group(0)
        with tempfile.TemporaryDirectory() as tmp:
            for machine, platform in (('armv6l', 'linux-armv6'), ('armv7l', 'linux-arm'), ('aarch64', 'linux-arm64'),
                                      ('x86_64', 'linux-x86_64')):
                write(os.path.join(tmp, 'uname'),
                      '#!/bin/sh\ncase "$1" in -s) echo Linux ;; *) echo %s ;; esac\n' % machine)
                os.chmod(os.path.join(tmp, 'uname'), 0o755)
                out = subprocess.run(['bash', '-c', guess + '\nguess_platform'], capture_output=True, text=True,
                                     env=dict(os.environ, PATH=tmp + os.pathsep + os.environ['PATH']))
                self.assertEqual(out.stdout.strip(), platform, out.stderr)
        self.assertIn('  linux-armv6) ;;\n', script)
        self.assertIn('LINUX_ARCHS = x86_64 x86 arm armv6 arm64\n', read('Makefile'))

    def test_ci_runs_it_as_the_board_would(self):
        # qemu's default ARM processor has every instruction there is: on it
        # an engine that no Raspberry Pi Zero starts would pass each test
        text = read('.github', 'workflows', 'build-linux.yml')
        row = text[text.index('- arch: armv6\n'):text.index('    steps:\n')]
        for package in ('clang-18', 'binutils-arm-linux-gnueabihf', 'qemu-user-static'):
            self.assertIn(package, row)
        steps = [s for s in re.split(r'\n      - ', text[text.index('    steps:\n'):]) if s.startswith('name: ')]
        sets = [i for i, s in enumerate(steps) if 'QEMU_CPU=arm1176' in s]
        runs = [i for i, s in enumerate(steps) if re.search(r'^\s+(?:run: )?(?:python3|xvfb-run|tools/)', s, re.M)]
        self.assertEqual(len(sets), 1)
        self.assertLess(sets[0], runs[0])
        # for this build alone: an empty QEMU_CPU stops qemu, and the other
        # 32-bit ARM build is not one an ARM1176 runs
        self.assertIn("if: matrix.arch == 'armv6'\n", steps[sets[0]])
        self.assertEqual(text.count('QEMU_CPU'), 1)
        # on the system it is built against, and on a newer one
        self.assertIn('QEMU_LD_PREFIX=$PWD/prebuilt/raspbian-sysroot', steps[sets[0]])
        newest = [s for s in steps if 'QEMU_LD_PREFIX: ${{ github.workspace }}/raspbian-newest' in s]
        for tool in ('check_build_output.py linux-armv6-bin --server-test', 'lcs_tests.py', 'ide_smoke.py'):
            self.assertEqual(len([s for s in newest if tool in s]), 1, tool)


if __name__ == '__main__':
    unittest.main()
