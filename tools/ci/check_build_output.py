#!/usr/bin/env python3
"""Check that a build's output folder holds every engine and external.

    python3 tools/ci/check_build_output.py win-x64-bin
    python3 tools/ci/check_build_output.py linux-x86_64-bin

The folder's name says the platform. A missing file fails the check, so a
build that silently skipped a target does not pass CI. With --server-test the
server engine also runs tests/smoke/server-smoke.lc and must print what
tests/smoke/server-smoke.expected says.
"""

import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

ENGINES = ['oxtl7', 'standalone-community', 'installer', 'server-community']
EXTERNALS = ['revsecurity', 'revdb', 'revxml', 'revzip', 'revpdfprinter',
             'dbsqlite', 'dbmysql', 'dbodbc', 'dbpostgresql']
WINDOWS_ONLY = ['revbrowser', 'revfont', 'revspeech', 'revvideograbber']
# On macOS the GUI engines are app bundles and the externals loadable
# bundles, as the gyp files name them; revsecurity is a plain dylib.
MAC_ENGINES = ['oxtl7.app', 'Standalone-Community.app', 'Installer.app', 'server-community']
MAC_ONLY = ['revbrowser', 'revfont', 'revspeech', 'revvideograbber']


def expected_files(folder):
    name = os.path.basename(os.path.normpath(folder))
    if name.startswith('win-'):
        return ([e + '.exe' for e in ENGINES] +
                [x + '.dll' for x in EXTERNALS + WINDOWS_ONLY])
    if name.startswith('linux-'):
        return ENGINES + [x + '.so' for x in EXTERNALS]
    if name == 'mac-bin':
        return (MAC_ENGINES + ['revsecurity.dylib'] +
                [x + '.bundle' for x in EXTERNALS + MAC_ONLY if x != 'revsecurity'])
    raise SystemExit('cannot tell the platform from the folder name %r' % name)


def server_test(folder):
    name = os.path.basename(os.path.normpath(folder))
    exe = os.path.join(folder, 'server-community' + ('.exe' if name.startswith('win-') else ''))
    script = os.path.join(ROOT, 'tests', 'smoke', 'server-smoke.lc')
    with open(os.path.join(ROOT, 'tests', 'smoke', 'server-smoke.expected'), encoding='utf-8') as f:
        expected = f.read().replace('\r\n', '\n').strip()
    result = subprocess.run([exe, script], capture_output=True, timeout=120)
    output = result.stdout.decode('utf-8', 'replace').replace('\r\n', '\n').strip()
    if result.returncode != 0 or output != expected:
        print('server smoke test failed (exit %d)' % result.returncode)
        print('--- expected\n%s\n--- got\n%s' % (expected, output))
        if result.stderr:
            print('--- stderr\n%s' % result.stderr.decode('utf-8', 'replace'))
        return False
    print('server smoke test passed')
    return True


def main(argv):
    args = [a for a in argv[1:] if not a.startswith('--')]
    if len(args) != 1:
        print(__doc__)
        return 2
    folder = args[0]
    missing = [f for f in expected_files(folder) if not os.path.exists(os.path.join(folder, f))]
    for f in missing:
        print('missing: %s' % os.path.join(folder, f))
    ok = not missing
    if ok:
        print('%s: all %d engines and externals are there' % (folder, len(expected_files(folder))))
    if ok and '--server-test' in argv:
        ok = server_test(folder)
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv))
