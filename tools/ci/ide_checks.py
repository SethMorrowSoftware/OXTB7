#!/usr/bin/env python3
"""Check the IDE's scripts with the IDE engine of a package.

    python3 tools/ci/ide_checks.py OXTB7-linux-x86_64

<package> is a folder made by tools/package.py, with the IDE engine
(oxtb7) and its Toolset and Plugins (on macOS they are inside its
oxtb7.app). The engine runs each check with -ui,
without the IDE, so no window opens and no display is needed.

1. Every script of the Toolset and Plugins is compiled
   (tools/ci/ide-compile-check.livecodescript) and the errors are compared
   with tools/ci/ide-compile-baseline.txt. A script that does not compile
   has no handlers at all in the IDE, which nothing else would notice
   (OXT Lite 7's Application Overview menu of controls), so an error that
   is not in the baseline fails the check.
2. Each tests/ide/*.livecodescript is run against the package's Toolset.
   A test writes a PASS or FAIL line for each thing it checks, then DONE;
   any FAIL, or no DONE, fails the check. A SKIP line is taken on
   Windows only, where -ui measures no text.

3. On Linux and FreeBSD, the engine is started with no display, and with
   a display whose name holds a quote and a command: it must say what is
   wrong (with no product's name: a standalone says it too) and run
   nothing that was in the name.

The exit code is 0 when everything passed.
"""

import glob
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
COMPILE_CHECK = os.path.join(HERE, 'ide-compile-check.livecodescript')
BASELINE = os.path.join(HERE, 'ide-compile-baseline.txt')
TESTS = os.path.join(REPO, 'tests', 'ide')
ENGINE_NAMES = ('oxtb7', 'oxtb7.exe')


def find_engine(package):
    for name in ENGINE_NAMES:
        path = os.path.join(package, name)
        if os.path.isfile(path):
            return path
    # macOS: the engine is inside the app (tools/package.py)
    path = os.path.join(package, 'oxtb7.app', 'Contents', 'MacOS', 'oxtb7')
    if os.path.isfile(path):
        return path
    raise SystemExit('no IDE engine (%s, or oxtb7.app) in %s' % (' or '.join(ENGINE_NAMES), package))


def tools_folder(package):
    """The folder that holds the package's Toolset and Plugins: the
    package itself, or on macOS the app's Contents/Tools"""
    inside = os.path.join(package, 'oxtb7.app', 'Contents', 'Tools')
    return inside if os.path.isdir(inside) else package


def read_baseline(path=BASELINE):
    with open(path, encoding='utf-8') as f:
        return [line.rstrip('\n') for line in f if line.strip() and not line.startswith('#')]


def compare(found, allowed):
    """(new, gone): the errors not in the baseline, and the baseline's
    errors that are no longer found."""
    return ([e for e in found if e not in allowed], [e for e in allowed if e not in found])


def run(engine, script, env, timeout):
    full = dict(os.environ)
    full.update(env)
    return subprocess.run([engine, '-ui', script], env=full, cwd=os.path.dirname(engine),
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=timeout)


def compile_check(engine, package, work):
    out = os.path.join(work, 'errors.txt')
    proc = run(engine, COMPILE_CHECK, {'OXT_CHECK_ROOT': package, 'OXT_CHECK_OUT': out}, 900)
    summary = [line for line in proc.stdout.decode('utf-8', 'replace').splitlines()
               if line.startswith(('SUMMARY', 'FATAL'))]
    print('\n'.join(summary))
    if proc.returncode != 0 or not os.path.isfile(out):
        print('the compile check did not run (exit code %d)' % proc.returncode)
        return False
    with open(out, encoding='utf-8') as f:
        found = [line.rstrip('\n') for line in f if line.strip()]
    new, gone = compare(found, read_baseline())
    for error in new:
        print('::error title=IDE script does not compile::%s' % error)
    for error in gone:
        print('no longer found, take it out of %s: %s' % (os.path.relpath(BASELINE, REPO), error))
    return not new


# where a test may say SKIP: with -ui the engine on Windows loads no
# fonts and measures every word 0 wide, so a check of where words end
# has nothing to check. Anywhere else a SKIP is a failure, so that a
# test cannot go quiet on a platform that can run it.
SKIP_PLATFORMS = ('win32',)


def judge(lines, platform):
    """(the lines that fail, the lines skipped) of a test's output"""
    skips = [line for line in lines if line.startswith('SKIP')]
    failed = [line for line in lines if not line.startswith(('PASS', 'DONE', 'SKIP'))]
    if platform not in SKIP_PLATFORMS:
        return failed + skips, []
    return failed, skips


def proc_code(ended):
    """The exit code in ide_tests' "the engine ended with N" (None: it ran out of time)"""
    if not ended.startswith('the engine ended with '):
        return None
    return int(ended.rsplit(' ', 1)[1])


def crash_line(code):
    """The FAIL line for an engine stopped by a signal: a code under 0, the
    engine's own 255 after "exiting on signal", or Windows' 0xC0000005 and
    its like. Empty for an engine that ended itself."""
    if code is None:
        return ''
    if code < 0 or code == 255 or code >= 0xC0000000:
        return 'FAIL the engine crashed after the test (it ended with %d)' % code
    return ''


def ide_tests(engine, package, work):
    ok = True
    for script in sorted(glob.glob(os.path.join(TESTS, '*.livecodescript'))):
        name = os.path.basename(script)
        out = os.path.join(work, name + '.txt')
        ended = 'ran out of time'
        try:
            # with "/" on Windows too, as the engine writes a path: the
            # tests take the package's folder from it (item 1 to -2 by "/")
            proc = run(engine, script, {'OXTB7_TOOLSET': os.path.join(package, 'Toolset').replace(os.sep, '/'),
                                 'OXTB7_TEST_OUT': out}, 120)
            # under 0: the signal that stopped the engine (-11, a crash)
            ended = 'the engine ended with %d' % proc.returncode
        except subprocess.TimeoutExpired:
            pass
        lines = []
        if os.path.isfile(out):
            with open(out, encoding='utf-8', errors='replace') as f:
                lines = [line.rstrip('\n') for line in f if line.strip()]
        failed, skipped = judge(lines, sys.platform)
        # A test writes its results and then quits; an engine that crashed
        # as it quit (scale-ticks did, on macOS and Linux) had passed every
        # check and was counted as passed. A signal is a failure.
        crashed = crash_line(proc_code(ended))
        if crashed:
            failed = failed + [crashed]
        if failed or 'DONE' not in lines:
            ok = False
            print('%s: FAILED' % name)
            for line in failed:
                print('::error title=%s::%s' % (name, line))
            if 'DONE' not in lines:
                print('::error title=%s::the test did not finish (%s); its last line was: %s'
                      % (name, ended, lines[-1] if lines else '(none)'))
        elif skipped:
            print('%s: %d passed, %d skipped' % (name, len(lines) - 1 - len(skipped), len(skipped)))
            for line in skipped:
                print('  ' + line)
        else:
            print('%s: %d passed' % (name, len(lines) - 1))
    return ok


# what the engine says when it cannot open a display (lnxdcs.cpp)
NO_DISPLAY_WORDS = 'This application could not start because'


def no_display_check(engine, work):
    """The engine with no display, and with one whose name would run a
    command if it reached a shell unquoted: True when each says why it
    cannot start, names no product, runs nothing, and quits with status 1,
    as it did before it said why."""
    if not sys.platform.startswith(('linux', 'freebsd')):
        return True
    marker = os.path.join(work, 'display-name-ran')
    script = os.path.join(work, 'quit.livecodescript')
    with open(script, 'w', encoding='utf-8') as f:
        f.write('script "noDisplay"\non startup\n   quit\nend startup\n')
    ok = True
    for display in (None, "nohost:9'; touch '%s'; echo '" % marker):
        env = dict(os.environ)
        env.pop('WAYLAND_DISPLAY', None)
        if display is None:
            env.pop('DISPLAY', None)
        else:
            env['DISPLAY'] = display
        try:
            proc = subprocess.run([engine, script], env=env, cwd=os.path.dirname(engine),
                                  stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT, timeout=60)
            said = proc.stdout.decode('utf-8', 'replace')
            code = proc.returncode
        except subprocess.TimeoutExpired:
            said, code = '(still running after 60 seconds)', None
        what = 'no display' if display is None else 'a display name with a quote'
        problems = []
        # (1, as gdk_init quit: a launcher that reads it sees what it did)
        if code != 1:
            problems.append('exit code %s, not 1' % code)
        if NO_DISPLAY_WORDS not in said:
            problems.append('no "%s"' % NO_DISPLAY_WORDS)
        if 'LiveCode' in said:
            problems.append('it names LiveCode')
        if os.path.exists(marker):
            problems.append('it ran the command in the display name')
        if problems:
            ok = False
            print('::error title=Start with %s::%s' % (what, '; '.join(problems)))
            print(said[-2000:])
        else:
            print('start with %s: says why, exit code %d' % (what, code))
    return ok


def main(argv):
    if len(argv) != 1:
        print(__doc__)
        return 2
    package = os.path.abspath(argv[0])
    engine = find_engine(package)
    package = tools_folder(package)
    with tempfile.TemporaryDirectory() as work:
        compiled = compile_check(engine, package, work)
        tested = ide_tests(engine, package, work)
        displayed = no_display_check(engine, work)
    return 0 if compiled and tested and displayed else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
