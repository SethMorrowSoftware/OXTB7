#!/usr/bin/env python3
"""Make the Raspberry Pi OS sysroot the ARMv6 build cross-compiles against.

    python3 tools/raspbian_sysroot.py [<folder>] [--suite <name>]

The Raspberry Pi 1 and Zero have an ARMv6 processor. The armhf libraries of
Debian and Ubuntu are ARMv7 code, and so are the C start-up files and the
libgcc of their arm-linux-gnueabihf compiler, which become part of every
program it links: such a program ends with "Illegal instruction" on those
boards. The 32-bit Raspberry Pi OS is Raspbian, Debian's packages built for
ARMv6, so the headers, the C runtime and the libraries come from its archive.

The folder defaults to prebuilt/raspbian-sysroot (where tools/build-linux.sh
--arch armv6 and tools/build_prebuilts.py look). It gets what the build
compiles and links against, and what the engine loads when it runs (GTK 2,
Pango, Xft and fonts), so that an ARMv6 engine can be tested with it:

    QEMU_CPU=arm1176 QEMU_LD_PREFIX=prebuilt/raspbian-sysroot \\
        qemu-arm-static linux-armv6-bin/server-community script.lc

The archive's index is checked against the Raspbian archive key
(tools/raspbian-archive-key.asc) and every package against the SHA-256 the
index gives, so any mirror will do. A folder already made is left as it is;
delete it to make it again.

--suite makes the folder from another release than SUITE, with only the
libraries and fonts the engine loads: to try a build on a newer Raspberry
Pi OS.

Needs gpgv and dpkg-deb, which every Debian and Ubuntu has.
"""

import base64
import concurrent.futures
import hashlib
import io
import lzma
import os
import posixpath
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_DEST = os.path.join(ROOT, 'prebuilt', 'raspbian-sysroot')

# The oldest release still in the archive (Raspberry Pi OS 11). A program
# linked with its libraries runs on every later one as well; for the ones
# before it, back to Raspbian 9, there is tools/armv6_glibc.c.
SUITE = 'bullseye'

# Raspbian's archive, Raspberry Pi OS's own copy of it, and where Raspbian
# keeps the releases it has taken out of it
MIRRORS = (
    'https://archive.raspbian.org/raspbian',
    'http://raspbian.raspberrypi.com/raspbian',
    'http://legacy.raspbian.org/raspbian',
)

# The key that signs the archive, "Mike Thompson (Raspberry Pi Debian armhf
# ARMv6+VFP)": https://www.raspbian.org/RaspbianRepository
KEY_FILE = os.path.join(ROOT, 'tools', 'raspbian-archive-key.asc')
KEY = 'A0DA38D0D76E8B5D638872819165938D90FDDD2E'

ARCH = 'armhf'
TRIPLET = 'arm-linux-gnueabihf'
INDEX = 'main/binary-%s/Packages.xz' % ARCH

# With everything they depend on: what the engine loads when it runs
# (engine/src/linux.stubs), and fonts to draw with. Liberation Sans is what
# the IDE's Helvetica is on the desktop system: without it the IDE's words
# are DejaVu Sans, which is wider than their places ...
RUN = ['libstdc++6', 'libgtk2.0-0', 'libxinerama1', 'libxft2',
       'libpangoxft-1.0-0', 'libpangocairo-1.0-0', 'fonts-dejavu-core', 'fonts-liberation']
# ... and the C and C++ headers and runtime
BUILD = ['libc6-dev', 'libstdc++-10-dev']
# Without what they depend on, for OpenGL's headers (the engine loads no
# OpenGL library) and for the names the linker finds the X11 libraries and
# revpdfprinter's by. thirdparty/headers/linux/include has their headers.
BUILD_ALONE = ['libgl-dev', 'libglx-dev', 'libglu1-mesa-dev', 'libegl-dev',
               'libx11-dev', 'libxext-dev', 'libfontconfig-dev', 'libfreetype-dev',
               'libglib2.0-dev', 'libpango1.0-dev']

# Not followed: they run when a package is installed, or hold only pictures
SKIP = {'adwaita-icon-theme', 'debconf', 'dpkg', 'gtk-update-icon-cache',
        'hicolor-icon-theme', 'libc-dev-bin', 'librsvg2-common', 'perl-base',
        'rpcsvc-proto', 'shared-mime-info', 'ucf', 'x11-common'}

# What is kept of the packages: the programs, manuals and translations are
# the installed system's. etc/fonts is fontconfig's configuration.
KEEP = ['etc/fonts', 'lib', 'usr/include', 'usr/lib', 'usr/share/X11',
        'usr/share/fontconfig', 'usr/share/fonts']

# What fonts.conf has for "and the files in the folder conf.d"
FONT_SETTINGS = '<include ignore_missing="yes">conf.d</include>'

# Says what a folder holds: the suite, then each package and its version
MARKER = '.oxtb7-packages'

# Files the build, and an engine that runs, cannot do without
CHECKS_RUN = ['lib/ld-linux-armhf.so.3', 'usr/lib/%s/libgtk-x11-2.0.so.0' % TRIPLET,
              'usr/lib/%s/libstdc++.so.6' % TRIPLET, 'etc/fonts/fonts.conf']
CHECKS_BUILD = ['usr/include/stdio.h', 'usr/include/GL/glx.h', 'usr/include/GL/glu.h',
                'usr/lib/%s/crt1.o' % TRIPLET, 'usr/lib/%s/libc.so' % TRIPLET,
                'usr/lib/gcc/%s/10/crtbegin.o' % TRIPLET, 'usr/lib/gcc/%s/10/libgcc.a' % TRIPLET,
                'usr/lib/%s/libX11.so' % TRIPLET, 'usr/lib/%s/libXext.so' % TRIPLET,
                'usr/lib/%s/libfontconfig.so' % TRIPLET, 'usr/lib/%s/libfreetype.so' % TRIPLET,
                'usr/lib/%s/libgobject-2.0.so' % TRIPLET, 'usr/lib/%s/libpangoft2-1.0.so' % TRIPLET]


def log(msg):
    print('raspbian_sysroot: ' + msg, flush=True)


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''):
            h.update(block)
    return h.hexdigest()


def download(path, dest, mirrors=MIRRORS, want=None, urlopen=urllib.request.urlopen):
    """Download path, relative to the archive, from the first mirror that has
    it, and with want, has it with that SHA-256."""
    for mirror in mirrors:
        url = mirror + '/' + urllib.parse.quote(path, safe='/~')
        try:
            with urlopen(url, timeout=60) as r, open(dest + '.part', 'wb') as f:
                shutil.copyfileobj(r, f, 1 << 20)
        except OSError as e:
            log('%s: %s' % (url, e))
            continue
        if want and sha256(dest + '.part') != want:
            log('%s: not the file the index lists' % url)
            continue
        os.replace(dest + '.part', dest)
        return dest
    raise SystemExit('no mirror has the right ' + path)


# --- the archive's index ----------------------------------------------------

def dearmor(text):
    """The bytes of an ASCII-armoured OpenPGP key (gpgv reads no armour)."""
    body = text.split('-----BEGIN PGP PUBLIC KEY BLOCK-----', 1)[1].split('-----END', 1)[0]
    lines = body.replace('\r', '').split('\n')
    # headers such as "Version:" end at an empty line; the last line is a
    # checksum that begins with =
    lines = lines[lines.index('', 1) + 1:] if any(':' in l for l in lines) else lines
    return base64.b64decode(''.join(l for l in lines if not l.startswith('=')))


def verified(inrelease, work, key_file=KEY_FILE, key=KEY):
    """The text of an InRelease file, when the archive's key signed it.

    What gpgv writes out is used, never the file itself, which can hold
    lines outside the signature."""
    keyring = os.path.join(work, 'archive-key.gpg')
    with open(key_file, encoding='ascii') as f, open(keyring, 'wb') as out:
        out.write(dearmor(f.read()))
    release = os.path.join(work, 'Release')
    r = subprocess.run(['gpgv', '--status-fd', '1', '--keyring', keyring,
                        '--output', release, inrelease], capture_output=True, text=True)
    # VALIDSIG's last word is the fingerprint of the primary key
    signers = {l.split()[-1] for l in r.stdout.splitlines() if l.startswith('[GNUPG:] VALIDSIG ')}
    if key not in signers:
        raise SystemExit('the archive index is not signed by the Raspbian archive key\n' + r.stderr)
    with open(release, encoding='utf-8') as f:
        return f.read()


def release_field(text, name):
    m = re.search(r'^%s: *(.*)$' % re.escape(name), text, re.M)
    return m.group(1).strip() if m else ''


def release_sum(text, path):
    """The SHA-256 a Release file gives for one of the archive's indexes."""
    section = re.search(r'^SHA256:[^\n]*\n((?: [^\n]*\n?)+)', text, re.M)
    for line in (section.group(1) if section else '').splitlines():
        parts = line.split()
        if len(parts) == 3 and parts[2] == path:
            return parts[0]
    raise SystemExit('the archive index does not list ' + path)


def newer(a, b):
    """Whether Debian version a is later than b."""
    return subprocess.run(['dpkg', '--compare-versions', a, 'gt', b]).returncode == 0


def packages(text):
    """{name: {field: value}} from a Packages file, the newest of each."""
    found = {}
    for paragraph in text.split('\n\n'):
        entry = dict(re.findall(r'^([A-Za-z0-9-]+): *(.*)$', paragraph, re.M))
        name = entry.get('Package')
        if not name or not entry.get('Filename') or not re.fullmatch(r'[0-9a-f]{64}', entry.get('SHA256', '')):
            continue
        if name not in found or newer(entry['Version'], found[name]['Version']):
            found[name] = entry
    return found


def depends(entry):
    """What a package needs: a list of lists of alternatives, names only."""
    needs = ', '.join(v for v in (entry.get('Pre-Depends'), entry.get('Depends')) if v)
    return [[re.split(r'[ (:\[]', alt.strip(), maxsplit=1)[0] for alt in group.split('|')]
            for group in needs.split(',') if group.strip()]


def real_name(index, name):
    """name, or the package that stands for it: Debian 13 renamed the armhf
    libraries whose time_t has 64 bits now (libgtk2.0-0 is libgtk2.0-0t64)."""
    if name in index:
        return name
    if name + 't64' in index:
        return name + 't64'
    for other in sorted(index):
        if name in [p.split('(')[0].strip() for p in index[other].get('Provides', '').split(',')]:
            return other
    return None


def resolve(index, names, alone=()):
    """The packages to unpack: names with all they depend on, and the ones in
    alone without."""
    chosen, todo = [], list(names)
    while todo:
        name = real_name(index, todo.pop(0))
        if name in chosen:
            continue
        if name is None:
            raise SystemExit('the archive has no package for one of: ' + ', '.join(names))
        chosen.append(name)
        for group in depends(index[name]):
            if SKIP.intersection(group):
                continue
            known = [n for n in (real_name(index, alt) for alt in group) if n]
            if not known:
                raise SystemExit('%s needs %s, which the archive does not have' % (name, ' or '.join(group)))
            if not set(known).intersection(chosen):
                todo.append(known[0])
    for name in alone:
        found = real_name(index, name)
        if found is None:
            raise SystemExit('the archive has no package ' + name)
        if found not in chosen:
            chosen.append(found)
    return chosen


# --- the folder ---------------------------------------------------------------

def kept(name):
    """Whether a package's file is one the folder keeps (KEEP)."""
    return any(name == k or name.startswith(k + '/') for k in KEEP)


def merged(name):
    """Where the installed system has a package's file: /lib is a link to
    /usr/lib there, whichever of them the package names. (With two folders
    the loader looks for each library in one that lacks it first, and under
    qemu-user takes this machine's, if it has one.)"""
    return 'usr/' + name if name == 'lib' or name.startswith('lib/') else name


def link_text(name, target):
    """What the link name should say to lead to target, inside the folder.

    A link to /lib/... means the sysroot's lib, not this machine's, so every
    link is made relative; one that leads out of the folder is refused."""
    inside = posixpath.normpath(target.lstrip('/') if target.startswith('/')
                                else posixpath.join(posixpath.dirname(name), target))
    if inside == '..' or inside.startswith('../'):
        raise SystemExit('a link leads out of the sysroot: %s -> %s' % (name, target))
    return posixpath.relpath(merged(inside), posixpath.dirname(merged(name)) or '.')


def unpack(tar, dest):
    """Unpack the files of a package (an open tarfile) that KEEP names."""
    for member in tar:
        name = posixpath.normpath(member.name.lstrip('/'))
        if not kept(name):
            continue
        path = os.path.join(dest, *merged(name).split('/'))
        if member.isdir():
            os.makedirs(path, exist_ok=True)
            continue
        os.makedirs(os.path.dirname(path), exist_ok=True)
        if os.path.lexists(path):
            os.remove(path)
        if member.issym():
            os.symlink(link_text(name, member.linkname), path)
        elif member.islnk():
            os.link(os.path.join(dest, *merged(posixpath.normpath(member.linkname)).split('/')), path)
        elif member.isfile():
            with open(path, 'wb') as f:
                shutil.copyfileobj(tar.extractfile(member), f)
            os.chmod(path, 0o755 if member.mode & 0o100 else 0o644)
        else:
            raise SystemExit('neither a file, a folder nor a link: ' + name)


def unpack_deb(deb, dest):
    with subprocess.Popen(['dpkg-deb', '--fsys-tarfile', deb], stdout=subprocess.PIPE) as p:
        with tarfile.open(fileobj=p.stdout, mode='r|') as tar:
            unpack(tar, dest)
        # (what is left after the archive's end, so that dpkg-deb can finish)
        shutil.copyfileobj(p.stdout, io.BytesIO())
    if p.returncode:
        raise SystemExit('dpkg-deb could not read ' + deb)


def name_font_settings(fonts):
    """Have etc/fonts/fonts.conf name each settings file, not their folder.

    Raspberry Pi OS 11's fontconfig lists the folder with 32-bit file
    offsets. A board's kernel gives a 32-bit program offsets that fit; under
    qemu-user it gets those of this machine's disk, which do not, and the
    list is empty ("Value too large for defined data type"). Without its
    settings fontconfig does not know that Helvetica is Liberation Sans."""
    conf = os.path.join(fonts, 'fonts.conf')
    with open(conf, encoding='utf-8') as f:
        text = f.read()
    if FONT_SETTINGS not in text:
        raise SystemExit('%s does not say %s' % (conf, FONT_SETTINGS))
    names = sorted(n for n in os.listdir(os.path.join(fonts, 'conf.d')) if re.fullmatch(r'[0-9].*\.conf', n))
    with open(conf, 'w', encoding='utf-8') as f:
        f.write(text.replace(FONT_SETTINGS, '\n\t'.join(
            FONT_SETTINGS.replace('conf.d', 'conf.d/' + n) for n in names)))


def finish(dest):
    """What the installed system has and no package's files hold, and what an
    engine run under qemu-user needs."""
    os.symlink('usr/lib', os.path.join(dest, 'lib'))
    # An empty cache: without one the loader, run under qemu-user, reads this
    # machine's, which can name libraries of another processor
    open(os.path.join(dest, 'etc', 'ld.so.cache'), 'w').close()
    fonts = os.path.join(dest, 'etc', 'fonts')
    if os.path.exists(os.path.join(fonts, 'fonts.conf')):
        name_font_settings(fonts)


def check(dest, wanted):
    missing = [c for c in wanted if not os.path.exists(os.path.join(dest, c))]
    if missing:
        raise SystemExit('the sysroot lacks: ' + ', '.join(missing))


def recipe(suite, names, alone):
    """The marker's first line: another list of packages makes the folder again."""
    return 'suite %s: %s; %s' % (suite, ' '.join(names), ' '.join(alone))


def made(dest, line):
    try:
        with open(os.path.join(dest, MARKER), encoding='utf-8') as f:
            return f.readline().rstrip('\n') == line
    except OSError:
        return False


def make(dest, suite=SUITE, mirrors=MIRRORS, urlopen=urllib.request.urlopen):
    build = suite == SUITE
    names, alone = (RUN + BUILD, BUILD_ALONE) if build else (RUN, [])
    checks = CHECKS_RUN + (CHECKS_BUILD if build else [])
    line = recipe(suite, names, alone)
    if made(dest, line):
        check(dest, checks)
        log('already made: ' + dest)
        return
    if os.path.exists(dest):
        # Replace a folder this tool made, never some other one by mistake
        if os.listdir(dest) and not os.path.isfile(os.path.join(dest, MARKER)):
            raise SystemExit('%s is there and this tool did not make it; remove it or choose another folder' % dest)
        shutil.rmtree(dest)
    os.makedirs(os.path.join(dest, 'etc'))
    # The marker first, without its first line, so that a folder a failed
    # run left half made is known and made again
    marker = os.path.join(dest, MARKER)
    open(marker, 'w').close()
    with tempfile.TemporaryDirectory() as work:
        log('the index of %s' % suite)
        release = verified(download('dists/%s/InRelease' % suite, os.path.join(work, 'InRelease'),
                                    mirrors, urlopen=urlopen), work)
        if suite not in (release_field(release, 'Codename'), release_field(release, 'Suite')):
            raise SystemExit('the archive index is of %s, not %s' % (release_field(release, 'Codename'), suite))
        xz = download('dists/%s/%s' % (suite, INDEX), os.path.join(work, 'Packages.xz'), mirrors,
                      release_sum(release, INDEX), urlopen)
        with lzma.open(xz, 'rt', encoding='utf-8') as f:
            index = packages(f.read())
        chosen = resolve(index, names, alone)
        size = sum(int(index[n].get('Size', 0)) for n in chosen)
        log('%d packages, %.0f MB' % (len(chosen), size / 1e6))

        def fetch(name):
            return download(index[name]['Filename'], os.path.join(work, name + '.deb'), mirrors,
                            index[name]['SHA256'], urlopen)
        with concurrent.futures.ThreadPoolExecutor(8) as pool:
            for deb in pool.map(fetch, chosen):
                unpack_deb(deb, dest)
                os.remove(deb)
    finish(dest)
    check(dest, checks)
    with open(marker, 'w', encoding='utf-8') as f:
        f.write(line + '\n' + ''.join('%s %s\n' % (n, index[n]['Version']) for n in chosen))
    log('ready: ' + dest)


def main(argv):
    args, suite = argv[1:], SUITE
    if '--suite' in args:
        i = args.index('--suite')
        if i + 1 >= len(args):
            raise SystemExit('--suite needs a name (bookworm, trixie, ...)')
        suite = args[i + 1]
        del args[i:i + 2]
    if len(args) > 1 or args[:1] and args[0].startswith('-'):
        print(__doc__)
        raise SystemExit(2)
    if not args and suite != SUITE:
        raise SystemExit('name a folder for %s: %s is the build\'s' % (suite, DEFAULT_DEST))
    make(os.path.abspath(args[0]) if args else DEFAULT_DEST, suite)


if __name__ == '__main__':
    main(sys.argv)
