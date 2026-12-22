#!/usr/bin/env python3
"""Run the smoke scripts (tests/smoke/*.lc) with the server engine under
Valgrind's memcheck and fail on any report.

    python3 tools/ci/memcheck_smoke.py <server engine> [--reports DIR]

Memcheck sees what the ordinary run and AddressSanitizer do not: a value
that is used before anything was put in it. Its first run (December 2026)
found that an image whose picture could not be read took its size and
number of frames from memory nothing had been written to
(tests/smoke/damaged-images). Each script must also print its .expected,
as in the ordinary run (check_build_output.py), so that a script that
stops early does not pass for want of reports.

Reports that memory was freed with another function than made it
(delete for what new[] or malloc made) are left out: the engine defines
operator new and delete itself, each as malloc and free
(engine/src/util.cpp), so every pairing frees the block in the same way.
Leaks are not looked for: the engine frees little as it quits.

Exit status 0 when every script printed what it should with no report, 1
when one did not, 2 when the check cannot run (no engine, no valgrind, no
scripts). Only the Python 3 standard library is used.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SMOKE = os.path.join(ROOT, 'tests', 'smoke')

# exitcode: a status no script gives, so a stop by memcheck is told from a
# failure of the script
STATUS = 97
OPTIONS = ('-q', '--show-mismatched-frees=no', '--leak-check=no', '--track-origins=yes',
           '--num-callers=16', '--error-exitcode=%d' % STATUS)

# the first line of a report, after memcheck's "==PID== "
REPORT = re.compile(r'^==\d+== ([A-Z][a-z].*)$', re.M)


def reports(log):
    """The first lines of the reports in a memcheck log: what each is."""
    return REPORT.findall(log)


def same(output, expected):
    """A script's output is its .expected, whatever the line ends and the
    blank lines around it."""
    def norm(text):
        return text.replace('\r\n', '\n').replace('\r', '\n').strip()
    return norm(output) == norm(expected)


def run(engine, script, log, smoke=SMOKE, valgrind='valgrind', timeout=900):
    """Runs one script. Returns (exit status or None for no end, output)."""
    env = dict(os.environ, OXTB7_SMOKE_DIR=smoke.replace(os.sep, '/'))
    command = [valgrind] + list(OPTIONS) + ['--log-file=' + log, engine, os.path.join(smoke, script)]
    try:
        result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env,
                                timeout=timeout)
    except subprocess.TimeoutExpired as e:
        return None, (e.stdout or b'').decode('utf-8', 'replace')
    return result.returncode, result.stdout.decode('utf-8', 'replace')


def check(engine, folder, smoke=SMOKE, valgrind='valgrind', timeout=900):
    """Runs every script; returns the lines that say what went wrong."""
    problems = []
    for script in sorted(f for f in os.listdir(smoke) if f.endswith('.lc')):
        base = script[:-3]
        log = os.path.join(folder, base + '.memcheck.txt')
        status, output = run(engine, script, log, smoke, valgrind, timeout)
        text = ''
        if os.path.isfile(log):
            with open(log, errors='replace') as f:
                text = f.read()
        found = reports(text)
        with open(os.path.join(smoke, base + '.expected'), encoding='utf-8') as f:
            expected = f.read()
        if status is None:
            problems.append('%s: no end after %d s' % (base, timeout))
        elif found or status == STATUS:
            problems.append('%s: %d memcheck report%s' % (base, len(found), '' if len(found) == 1 else 's'))
            for what in sorted(set(found)):
                problems.append('    %d x %s' % (found.count(what), what))
        elif status != 0:
            problems.append('%s: exit status %d' % (base, status))
        elif not same(output, expected):
            problems.append('%s: no report, but it did not print its .expected' % base)
        else:
            print('%s: no report' % base)
            if os.path.isfile(log):
                os.remove(log)
    return problems


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('engine', help='the server engine (linux-<arch>-bin/server-community)')
    ap.add_argument('--reports', help='a folder to keep the logs with reports in')
    ap.add_argument('--valgrind', default='valgrind', help=argparse.SUPPRESS)
    ap.add_argument('--smoke', default=SMOKE, help=argparse.SUPPRESS)
    args = ap.parse_args(sys.argv[1:] if argv is None else argv)
    if not os.access(args.engine, os.X_OK):
        print('memcheck_smoke: no server engine at %s' % args.engine, file=sys.stderr)
        return 2
    if not shutil.which(args.valgrind):
        print('memcheck_smoke: valgrind is not installed', file=sys.stderr)
        return 2
    if not any(f.endswith('.lc') for f in os.listdir(args.smoke)):
        print('memcheck_smoke: no scripts in %s' % args.smoke, file=sys.stderr)
        return 2
    folder = args.reports or tempfile.mkdtemp(prefix='oxtb7-memcheck-')
    os.makedirs(folder, exist_ok=True)
    try:
        problems = check(os.path.abspath(args.engine), folder, args.smoke, args.valgrind)
    finally:
        if not args.reports:
            shutil.rmtree(folder, ignore_errors=True)
    for line in problems:
        print(line)
    if problems:
        print('::error::memcheck: %s' % '; '.join(p for p in problems if not p.startswith(' ')))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
