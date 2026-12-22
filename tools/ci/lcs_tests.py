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
import signal
import subprocess
import sys
import tempfile
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
TESTS = os.path.join(REPO, 'tests', 'lcs')
BASELINE = os.path.join(HERE, 'lcs-tests-baseline.txt')
# the runner's log of every assertion, written where it runs
TAP_LOG = '_test_suite.log'
# how many of a failed test's lines are printed
WHY_LINES = 12
# how many of the slowest groups of tests are listed
SLOWEST = 12
# results less than this many seconds apart came in one block
GROUP_GAP = 0.2
RUNNER = '_testrunner.livecodescript'
# The runner asks tput for its colours and prints whatever comes back, an
# error included: with no TERM (as on a CI runner) every result line read
# "PASStput: No value for $TERM and no -T specified". A dumb terminal has
# no colours, so tput prints nothing.
RUNNER_TERM = 'dumb'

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


# When each line of the runner's last run came, in seconds from its start:
# [(seconds, line)].
LINE_TIMES = []


# A test whose engine does not come back holds the whole run: the runner
# waits for it in shell(). When the runner has printed nothing for this many
# seconds, the engines it started are ended (on macOS after a look at where
# they are), the runner counts that test as failed and goes on to the next,
# and the run still ends with every other test's result and the reasons.
STALL = 300
# what was done about stalls in the last run, to print
STALLS = []


def descendants(pid):
    """The processes started by pid, and by those, nearest first (pgrep
    -P); [] where there is no pgrep"""
    found, todo = [], [pid]
    while todo:
        try:
            got = subprocess.run(['pgrep', '-P', str(todo.pop(0))], capture_output=True, text=True, timeout=20)
        except (OSError, subprocess.TimeoutExpired):
            return found
        kids = [int(k) for k in got.stdout.split() if k.isdigit()]
        found += kids
        todo += kids
    return found


def end_stalled(pid, engine_name):
    """Ends what the runner (pid) is waiting for; what was done, in words"""
    kids = descendants(pid)
    if not kids:
        return 'nothing had come from the runner for %d s, and it had started no process' % STALL
    where = ''
    if sys.platform == 'darwin':
        import io
        import contextlib
        import mac_diagnose
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            mac_diagnose.sample(engine_name)
        where = '\n' + said.getvalue().rstrip()
    for kid in reversed(kids):
        try:
            os.kill(kid, signal.SIGKILL)
        except OSError:
            pass
    return ('nothing had come from the runner for %d s: ended the %d process%s it was waiting for%s'
            % (STALL, len(kids), '' if len(kids) == 1 else 'es', where))


def run_timed(cmd, cwd, env, timeout, stall=None):
    """Runs the runner and notes when each of its lines comes (LINE_TIMES);
    (exit status, output), the status None when it ran out of time. The
    runner is then killed, and what it had printed is still returned: on
    macOS, where the suite did not finish in its time, that is the only
    account of which test it was in. A test that holds the runner for
    longer than stall seconds is ended (end_stalled; not on Windows)."""
    stall = STALL if stall is None else stall
    del LINE_TIMES[:]
    del STALLS[:]
    start = time.time()
    proc = subprocess.Popen(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT)
    chunks = []
    heard = [start]

    def read():
        for raw in iter(proc.stdout.readline, b''):
            chunks.append(raw)
            heard[0] = time.time()
            LINE_TIMES.append((heard[0] - start, raw.decode('utf-8', 'replace')))
    reader = threading.Thread(target=read, daemon=True)
    reader.start()
    status = None
    while True:
        try:
            status = proc.wait(timeout=min(5, max(0.1, start + timeout - time.time())))
            break
        except subprocess.TimeoutExpired:
            pass
        if time.time() - start >= timeout:
            proc.kill()
            proc.wait()
            break
        if os.name == 'posix' and time.time() - heard[0] >= stall:
            STALLS.append('after %d s: %s' % (time.time() - start, end_stalled(proc.pid, os.path.basename(cmd[0]))))
            heard[0] = time.time()
    reader.join(10)
    return status, b''.join(chunks).decode('utf-8', 'replace')


def durations(line_times):
    """[(seconds, "<file>: <test>", how many tests)], longest first. The
    runner's output comes through a pipe a block at a time, so results come
    in groups: a group's time is the time since the group before it (or the
    start), and it is named by its first test."""
    groups, seen, last, at_before = [], set(), 0.0, None
    for at, line in line_times:
        m = RESULT.match(ANSI.sub('', line).strip())
        if not m:
            continue
        name = '%s: %s' % (m.group(2), m.group(3))
        if name in seen:
            continue
        seen.add(name)
        if at_before is not None and at - at_before < GROUP_GAP:
            groups[-1][2] += 1
        else:
            groups.append([at - last, name, 1])
            last = at
        at_before = at
    return sorted((tuple(g) for g in groups), key=lambda g: -g[0])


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
        status, output = run_timed([os.path.abspath(engine), '-ui', RUNNER, 'run'], folder, env, timeout)
        return status, output, read_tap(folder)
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
    slow = durations(LINE_TIMES)[:SLOWEST]
    if slow:
        print('Where the time went (seconds, then the first of the tests whose results came together):')
        for seconds, name, count in slow:
            print('  %6.1f  %s%s' % (seconds, name, ' and %d more' % (count - 1) if count > 1 else ''))
    new, fixed = compare(results, known)
    ok = True
    for stall in STALLS:
        print('error: a test did not come back; ' + stall)
        ok = False
    if status is None:
        print('error: the runner ran out of time (%d s)' % args.timeout)
        if results:
            print('  the last test to report was %s; the runner\'s last lines were:' % results[-1][1])
        for line in ANSI.sub('', output).splitlines()[-6:]:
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
