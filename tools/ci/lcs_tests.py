#!/usr/bin/env python3
"""Run LiveCode 7's own engine tests (tests/lcs) with an engine of a build
and compare the failures with a baseline.

    python3 tools/ci/lcs_tests.py <engine> [--baseline FILE] [--platform NAME] [--log FILE]

<engine> is the standalone engine of a build (standalone-community in
linux-<arch>-bin), which runs tests/lcs/_testrunner.livecodescript with -ui,
as tests/lcs/Makefile's livecodescript-check does: no window opens and no
display is needed. The runner starts the engine again for each test file
and prints one line for each test handler ("PASS:  core/logic/logic:
TestAnd [8/8]"), then a summary.

The tests ran in LiveCode's CI in 2015; until this script nothing in OXTB7
ran them. They run in a copy of tests/lcs in a temporary folder, because
some of them write files where they run (tests/lcs/Test.txt).

The baseline (default tools/ci/lcs-tests-baseline.txt) lists the tests
known to fail, one "<file>: <test>" per line; "? " before one: it may fail
(a test that needs the internet). The check fails when a test fails that
is not in the baseline, when the runner prints no summary or runs out of
time; a test of the baseline that passed is listed, to be removed from it.
The exit code is 0 when the check passed.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
TESTS = os.path.join(REPO, 'tests', 'lcs')
BASELINE = os.path.join(HERE, 'lcs-tests-baseline.txt')
# the runner's log of every assertion, written where it runs
TAP_LOG = '_test_suite.log'
# how many of a failed test's lines are printed
WHY_LINES = 12
RUNNER = '_testrunner.livecodescript'
# The runner asks tput for its colours and prints whatever comes back, an
# error included: with no TERM (as on a CI runner) every result line read
# "PASStput: No value for $TERM and no -T specified". A dumb terminal has
# no colours, so tput prints nothing.
RUNNER_TERM = 'dumb'

# on macOS the engine's calls are read this many seconds before the time is
# up, and follow this line in what run() gives
WATCH_BEFORE = 45
WHERE = '--- where the engine was'

# colours, and the shift-in (\x0f) that the runner's "reset" prints after them
ANSI = re.compile(r'\x1b\[[0-9;]*m|\x1b\(B|[\x00-\x08\x0e-\x1f]')
# TesterRunPrintResults: "<outcome>: <file>: <test> [<ok>/<all>]"
RESULT = re.compile(r'^(PASS|FAIL|XPASS|XFAIL|SKIP):\s+(.+?): (\S+) \[\d+/\d+\]\s*$')
# TesterRunPrintSummary: "<n> OF <m> TESTS FAILED", "ALL <m> TESTS PASSED"...
SUMMARY = re.compile(r'^(\d+ OF \d+ TESTS FAILED|ALL \d+ TESTS (PASSED|BEHAVED AS EXPECTED)'
                     r'|All \d+ tests (passed|behaved as expected))\s*$')


def read_baseline(path):
    """{name: True if it may fail (a "? " entry), False if it fails}"""
    known = {}
    with open(path, encoding='utf-8') as f:
        for line in f:
            line = line.split(' #', 1)[0].strip()
            if not line or line.startswith('#'):
                continue
            maybe = line.startswith('? ')
            if maybe:
                line = line[2:].strip()
            known[line] = maybe
    return known


def parse(output):
    """[(outcome, "<file>: <test>")] for each test the runner reported (a
    test reported twice, as the runner does for a failure, counts once),
    and whether it printed its summary."""
    results, seen, summary = [], set(), False
    for line in ANSI.sub('', output).splitlines():
        line = line.strip()
        if SUMMARY.match(line):
            summary = True
            continue
        m = RESULT.match(line)
        if not m:
            continue
        name = '%s: %s' % (m.group(2), m.group(3))
        if name in seen:
            continue
        seen.add(name)
        results.append((m.group(1), name))
    return results, summary


def platform_baseline(baseline, platform):
    """The file of what fails on one build only (a 32-bit engine's dates
    after 2038), or None: lcs-tests-baseline-<platform>.txt beside the
    baseline"""
    if not platform:
        return None
    path = '%s-%s.txt' % (os.path.splitext(baseline)[0], platform)
    return path if os.path.isfile(path) else None


def read_tap(folder):
    """The runner's own log (_test_suite.log): each test's assertions"""
    try:
        with open(os.path.join(folder, TAP_LOG), encoding='utf-8', errors='replace') as f:
            return f.read()
    except OSError:
        return ''


def why(tap, name):
    """The lines of the runner's log that say why test "<file>: <test>"
    failed: its assertions that are not ok, and what it wrote beside them"""
    head = '### %s %s' % tuple(name.split(': ', 1))
    found, inside = [], False
    for line in tap.splitlines():
        if line.startswith('### '):
            inside = line.strip() == head
        elif inside and line.strip() and not line.startswith('ok'):
            found.append(line.rstrip())
    return found


def compare(results, known):
    """(new failures, baseline entries that passed)"""
    failed = [n for o, n in results if o in ('FAIL', 'XPASS')]
    new = [n for n in failed if n not in known]
    ran = set(n for o, n in results)
    fixed = [n for n, maybe in sorted(known.items())
             if not maybe and n in ran and n not in failed]
    return new, fixed


def where_it_is(engine):
    """On macOS, what each running process of the engine is doing: the
    main thread's calls as `sample` reads them, for a runner that is about
    to run out of time (a test that waits for ever names nothing else)"""
    try:
        pids = subprocess.run(['pgrep', '-f', os.path.abspath(engine)], capture_output=True,
                              text=True, timeout=10).stdout.split()
    except (OSError, subprocess.SubprocessError):
        return ''
    said = []
    for pid in pids:
        try:
            out = subprocess.run(['sample', pid, '1', '-mayDie'], capture_output=True,
                                 text=True, timeout=30).stdout
        except (OSError, subprocess.SubprocessError):
            continue
        said.append('\n'.join(sample_calls(out)))
    return '\n'.join(t for t in said if t)


def sample_calls(text, most=60):
    """The call graph's lines of one thread, the first, in a `sample`
    report"""
    lines, inside = [], False
    for line in text.splitlines():
        if line.startswith('Call graph:'):
            inside = True
        elif inside and (not line.strip() or line.startswith('Total number')):
            break
        elif inside:
            if lines and 'Thread_' in line:
                break
            lines.append(line.rstrip())
    return lines[:most]


def run(engine, timeout):
    """Runs the tests in a copy of tests/lcs; (status, output, the
    runner's log of every assertion), status None when the runner ran out
    of time."""
    work = tempfile.mkdtemp(prefix='oxtb7-lcs-')
    try:
        folder = os.path.join(work, 'lcs')
        shutil.copytree(TESTS, folder)
        env = dict(os.environ)
        for var in ('DISPLAY', 'WAYLAND_DISPLAY'):
            env.pop(var, None)
        env['TERM'] = RUNNER_TERM
        # on macOS, shortly before the time is up, what the engine is doing
        seen = []
        watch = None
        if sys.platform == 'darwin' and timeout > WATCH_BEFORE:
            watch = threading.Timer(timeout - WATCH_BEFORE, lambda: seen.append(where_it_is(engine)))
            watch.daemon = True
            watch.start()
        try:
            p = subprocess.run([os.path.abspath(engine), '-ui', RUNNER, 'run'], cwd=folder, env=env,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
            return p.returncode, p.stdout.decode('utf-8', 'replace'), read_tap(folder)
        except subprocess.TimeoutExpired as e:
            out = (e.stdout or b'').decode('utf-8', 'replace')
            if seen and seen[0]:
                out += '\n' + WHERE + '\n' + seen[0]
            return None, out, read_tap(folder)
        finally:
            if watch:
                watch.cancel()
    finally:
        shutil.rmtree(work, ignore_errors=True)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('engine', help='the standalone engine of a build')
    ap.add_argument('--baseline', default=BASELINE)
    ap.add_argument('--platform', help='a build\'s name, as linux-x86: the tests of '
                    'lcs-tests-baseline-<name>.txt, beside the baseline, are known too')
    ap.add_argument('--log', help='write the runner\'s whole output here')
    ap.add_argument('--timeout', type=int, default=900, help='seconds (default: %(default)s)')
    args = ap.parse_args(argv)
    if not os.path.isfile(args.engine):
        print('no engine: %s' % args.engine)
        return 2
    known = read_baseline(args.baseline)
    also = platform_baseline(args.baseline, args.platform)
    if also:
        known.update(read_baseline(also))
    status, output, tap = run(args.engine, args.timeout)
    if args.log:
        with open(args.log, 'w', encoding='utf-8') as f:
            f.write(ANSI.sub('', output))
            f.write('\n' + tap)
    results, summary = parse(output)
    counts = {}
    for outcome, name in results:
        counts[outcome] = counts.get(outcome, 0) + 1
    print('LiveCode Script tests (tests/lcs): %d tests: %s' % (
        len(results), ', '.join('%d %s' % (counts[o], o.lower()) for o in sorted(counts))))
    for outcome, name in results:
        if outcome in ('FAIL', 'XPASS'):
            print('  %-5s %s%s' % (outcome, name,
                                   ' (in the baseline)' if name in known else ''))
            for line in why(tap, name)[:WHY_LINES]:
                print('        | ' + line)
    new, fixed = compare(results, known)
    ok = True
    if status is None:
        print('error: the runner ran out of time (%d s); its last lines were:' % args.timeout)
        output, _, where = output.partition('\n' + WHERE + '\n')
        for line in ANSI.sub('', output).splitlines()[-6:]:
            print('  | ' + line)
        if where:
            print('the engine, shortly before, was in:')
            for line in where.splitlines():
                print('  | ' + line)
        ok = False
    elif not summary:
        print('error: the runner stopped without its summary (exit status %s)' % status)
        ok = False
    if not results:
        print('error: no test ran; the runner\'s last lines were:')
        for line in ANSI.sub('', output).splitlines()[-10:]:
            print('  | ' + line)
        ok = False
    if new:
        print('%d failed that are not in the baseline (%s):' % (len(new), args.baseline))
        for name in new:
            print('  NEW   ' + name)
        ok = False
    if fixed:
        print('Baseline entries that passed (remove them from the baseline):')
        for name in fixed:
            print('  FIXED ' + name)
    print('LiveCode Script tests: %s' % ('passed' if ok else 'FAILED'))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
