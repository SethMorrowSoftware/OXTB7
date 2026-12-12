#!/usr/bin/env python3
"""Make a portable OXTB7 folder from a build: the IDE, ready to run.

    python3 tools/package.py linux-x86_64-bin            # -> OXTB7-linux-x86_64/
    python3 tools/package.py win-x64-bin --out dist\\OXTB7

The engines the build leaves in <platform>-<arch>-bin/ cannot run the IDE
from there: the IDE (ide/Tools) has to sit beside the engine. This lays the
two out the way LiveCode 7's own installer did (Installer/package.txt):

    oxtl7[.exe], revpdfprinter, revsecurity     the IDE engine and its helpers
    Toolset/ Plugins/ Resources/ Documentation/ the IDE, from ide/Tools
    Externals/                                  revxml, revzip, revdb (and on
      Externals.txt                             Windows revbrowser, revfont,
      Database Drivers/                         revspeech, revvideograbber),
        Database Drivers.txt                    with the lists the IDE reads
    Runtime/<Platform>/<arch>/                  what Save as Standalone copies
      Standalone[.exe], Support/, Externals/    for this platform

The package holds only files from the build and from ide/Tools, so it changes
nothing in how the engine or the IDE behave.
"""

import os
import shutil
import stat
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IDE_TOOLS = os.path.join(ROOT, 'ide', 'Tools')
RSRC = os.path.join(ROOT, 'engine', 'rsrc')

# Build folder architecture -> (Runtime platform folder, Runtime arch folder),
# the names revsaveasstandalone.livecodescript looks for.
RUNTIME_FOLDERS = {
    ('linux', 'x86_64'): ('Linux', 'x86-64'),
    ('linux', 'x86'): ('Linux', 'x86-32'),
    ('linux', 'arm64'): ('Linux', 'arm64'),
    ('linux', 'arm'): ('Linux', 'armv7-hf'),
    ('linux', 'riscv64'): ('Linux', 'riscv64'),
    ('win', 'x64'): ('Windows', 'x86-64'),
    ('win', 'x86'): ('Windows', 'x86-32'),
}

# (name the IDE shows, file stem), in the order Installer/package.txt
# declares them.
EXTERNALS = {
    'linux': [('XML', 'revxml'), ('Revolution Zip', 'revzip')],
    'win': [('Speech', 'revspeech'), ('Video Grabber', 'revvideograbber'),
            ('XML', 'revxml'), ('Browser', 'revbrowser'),
            ('Revolution Zip', 'revzip'), ('Font Support', 'revfont')],
}
DATABASE = ('Database', 'revdb')
DRIVERS = [('MySQL', 'dbmysql'), ('ODBC', 'dbodbc'),
           ('PostgreSQL', 'dbpostgresql'), ('SqLite', 'dbsqlite')]
HELPERS = ['revpdfprinter', 'revsecurity']
WIN_MANIFESTS = ['w32-manifest-template.xml', 'w32-manifest-template-dpiaware.xml',
                 'w32-manifest-template-trustinfo.xml']


def platform_of(bin_folder):
    """('linux', 'x86_64') from linux-x86_64-bin, ('win', 'x64') from win-x64-bin."""
    name = os.path.basename(os.path.normpath(bin_folder))
    parts = name.split('-')
    if len(parts) == 3 and parts[2] == 'bin' and (parts[0], parts[1]) in RUNTIME_FOLDERS:
        return parts[0], parts[1]
    raise SystemExit('cannot tell the platform from the folder name %r '
                     '(expected linux-<arch>-bin or win-<arch>-bin)' % name)


def lib(platform, stem):
    return stem + ('.dll' if platform == 'win' else '.so')


def exe(platform, stem):
    return stem + ('.exe' if platform == 'win' else '')


def layout(platform, arch):
    """Return ([(source name in the bin folder, path in the package)], {list path: text}).

    Paths in the package use '/'.
    """
    runtime = 'Runtime/%s/%s' % RUNTIME_FOLDERS[(platform, arch)]
    files = [(exe(platform, 'oxtl7'), exe(platform, 'oxtl7'))]
    for h in HELPERS:
        files.append((lib(platform, h), lib(platform, h)))
    files.append((exe(platform, 'standalone-community'), runtime + '/' + exe(platform, 'Standalone')))
    for h in HELPERS:
        files.append((lib(platform, h), runtime + '/Support/' + lib(platform, h)))

    externals = EXTERNALS[platform] + [DATABASE]
    ext_list = ''.join('%s,%s\n' % (title, lib(platform, stem)) for title, stem in externals)
    drv_list = ''.join('%s,%s\n' % (title, lib(platform, stem)) for title, stem in DRIVERS)
    lists = {}
    for base in ('', runtime + '/'):
        for _, stem in externals:
            files.append((lib(platform, stem), base + 'Externals/' + lib(platform, stem)))
        for _, stem in DRIVERS:
            files.append((lib(platform, stem), base + 'Externals/Database Drivers/' + lib(platform, stem)))
        lists[base + 'Externals/Externals.txt'] = ext_list
        lists[base + 'Externals/Database Drivers/Database Drivers.txt'] = drv_list
    return files, lists


# Copied when the build made them (the Android deploy helper is not built
# everywhere); the package is complete without them.
def optional_files(platform):
    return [(lib(platform, 'revandroid'), 'Externals/' + lib(platform, 'revandroid'))]


def _copy_ide(out):
    def ignore(folder, names):
        # ide/Tools/Externals holds only a macOS list; the package writes its own.
        if os.path.normpath(folder) == os.path.normpath(os.path.join(IDE_TOOLS, 'Externals')):
            return [n for n in names if n == 'Externals.txt']
        return [n for n in names if n == '.DS_Store']
    shutil.copytree(IDE_TOOLS, out, ignore=ignore)


def package(bin_folder, out):
    platform, arch = platform_of(bin_folder)
    files, lists = layout(platform, arch)
    missing = sorted({src for src, _ in files if not os.path.isfile(os.path.join(bin_folder, src))})
    if missing:
        raise SystemExit('%s is missing %s' % (bin_folder, ', '.join(missing)))
    if os.path.exists(out):
        # Replace an earlier package, never some other folder by mistake.
        if not (os.path.isdir(os.path.join(out, 'Toolset')) and
                os.path.isfile(os.path.join(out, exe(platform, 'oxtl7')))):
            raise SystemExit('%s is there and is not an OXTB7 package; '
                             'remove it or choose another --out' % out)
        shutil.rmtree(out)
    _copy_ide(out)
    files += [(src, dest) for src, dest in optional_files(platform)
              if os.path.isfile(os.path.join(bin_folder, src))]
    for src, dest in files:
        target = os.path.join(out, *dest.split('/'))
        os.makedirs(os.path.dirname(target), exist_ok=True)
        shutil.copy2(os.path.join(bin_folder, src), target)
        if platform != 'win':
            mode = os.stat(target).st_mode
            os.chmod(target, mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    for dest, text in lists.items():
        target = os.path.join(out, *dest.split('/'))
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
    if platform == 'win':
        runtime = os.path.join(out, 'Runtime', *RUNTIME_FOLDERS[(platform, arch)])
        for name in WIN_MANIFESTS:
            shutil.copy2(os.path.join(RSRC, name), os.path.join(runtime, name))
        icons = os.path.join(runtime, 'Support', 'Sample Icons')
        os.makedirs(icons, exist_ok=True)
        for name in ('genericapp.ico', 'genericdoc.ico'):
            src = os.path.join(IDE_TOOLS, 'Resources', 'Sample Icons', name)
            if os.path.isfile(src):
                shutil.copy2(src, os.path.join(icons, name))
    return out


def main(argv):
    args = argv[1:]
    out = None
    if '--out' in args:
        i = args.index('--out')
        if i + 1 >= len(args):
            raise SystemExit('--out needs a folder')
        out = args[i + 1]
        del args[i:i + 2]
    if len(args) != 1:
        print(__doc__)
        raise SystemExit(2)
    platform, arch = platform_of(args[0])
    out = out or os.path.join(ROOT, 'OXTB7-%s-%s' % (platform, arch))
    package(args[0], out)
    print('%s: the IDE is %s' % (out, exe(platform, 'oxtl7')))


if __name__ == '__main__':
    main(sys.argv)
