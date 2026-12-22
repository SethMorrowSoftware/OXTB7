#!/usr/bin/env python3
"""Run the engine's tests with engines built with AddressSanitizer and fail
on any report.

    python3 tools/ci/asan_tests.py <folder> [--reports DIR]

<folder> holds standalone-community and server-community as
"tools/build-linux.sh --asan" builds them
(build-linux-<arch>/livecode/out-asan/Release). Two sets of tests run:

  - LiveCode 7's script tests (tests/lcs), through tools/ci/lcs_tests.py and
    its baseline, with the standalone engine;
  - the smoke scripts (tests/smoke/*.lc) with the server engine. Only their
    exit status is checked here, not their output: the sanitizer's allocator
    refuses the very large blocks some damaged files ask for, so a script
    may say "out of memory" where the ordinary engine says "refused". The
    ordinary build compares their output (check_build_output.py);
  - the CGI requests of tests/smoke/cgi (tools/ci/server_cgi_check.py),
    with the server engine.

AddressSanitizer stops the engine at the first fault it sees (a read or
write outside a block, a use of freed memory, an overlapping copy) and
writes a report to <reports>/asan.<pid>. The check fails when there is any
report, when a script test fails that is not in the baseline, or when a
smoke script ends with a status other than 0. Each report is summed up in
one line: the fault and the first frame of the engine's own code.

Leaks are not looked for (detect_leaks=0): the engine frees little as it
quits, as it always has.
"""

import argparse
import glob
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
SMOKE = os.path.join(REPO, 'tests', 'smoke')

# exitcode=86: a status no test gives, so a stop by the sanitizer is told
# from a failure. allocator_may_return_null: a block too large to give is
# "no memory" to the engine, as from malloc, not a stop.
OPTIONS = ('detect_leaks=0:detect_stack_use_after_return=0:allocator_may_return_null=1:'
           'verify_asan_link_order=0:exitcode=86:log_path=%s')

FAULT = re.compile(r'ERROR: AddressSanitizer: ([\w-]+)')
FRAME = re.compile(r'^\s*#\d+ 0x[0-9a-f]+ in (.+?) (\S+?):(\d+)(?::\d+)?\s*$')
# frames of the sanitizer's own interceptors and of the C library's headers
NOT_OURS = ('/libsanitizer/', '/usr/include/')


def summarize(text):
    """"<fault> in <function> (<file>:<line>)" for a report's text; the
    frame is the first one in the engine's own code, when one names a
    source file."""
    m = FAULT.search(text)
    fault = m.group(1) if m else 'report'
    for line in text.splitlines():
        f = FRAME.match(line)
        if f and not any(part in f.group(2) for part in NOT_OURS):
            path = f.group(2)
            while path.startswith('../'):
                path = path[3:]
            return '%s in %s (%s:%s)' % (fault, f.group(1), path, f.group(3))
    return fault


def reports(folder):
    """[(file name, summary)] of the reports in a folder, oldest first"""
    out = []
    for path in sorted(glob.glob(os.path.join(folder, 'asan.*')), key=os.path.getmtime):
        with open(path, encoding='utf-8', errors='replace') as f:
            out.append((os.path.basename(path), summarize(f.read())))
    return out


def run_smoke(server, env):
    """[(script, status)] for each tests/smoke/*.lc; status None when it
    ran out of time"""
    out = []
    env = dict(env, OXTB7_SMOKE_DIR=SMOKE.replace(os.sep, '/'))
    for script in sorted(f for f in os.listdir(SMOKE) if f.endswith('.lc')):
        try:
            p = subprocess.run([server, os.path.join(SMOKE, script)], env=env, timeout=900,
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            out.append((script, p.returncode))
        except subprocess.TimeoutExpired:
            out.append((script, None))
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('folder', help='the folder of the engines built with --asan')
    ap.add_argument('--reports', help='keep the reports here (default: a temporary folder)')
    args = ap.parse_args(argv)

    standalone = os.path.join(args.folder, 'standalone-community')
    server = os.path.join(args.folder, 'server-community')
    for engine in (standalone, server):
        if not os.path.isfile(engine):
            print('no engine: %s' % engine)
            return 2

    folder = os.path.abspath(args.reports or tempfile.mkdtemp(prefix='oxtb7-asan-'))
    os.makedirs(folder, exist_ok=True)
    for old in glob.glob(os.path.join(folder, 'asan.*')):
        os.remove(old)
    env = dict(os.environ, ASAN_OPTIONS=OPTIONS % os.path.join(folder, 'asan'))

    ok = True
    lcs = subprocess.run([sys.executable, os.path.join(HERE, 'lcs_tests.py'), standalone,
                          '--timeout', '3600'], env=env)
    if lcs.returncode != 0:
        ok = False

    for script, status in run_smoke(os.path.abspath(server), env):
        if status == 0:
            print('%s ran' % script)
        else:
            print('%s: %s' % (script, 'ran out of time' if status is None else 'exit status %d' % status))
            ok = False

    # and as a web server starts it: the CGI requests of tests/smoke/cgi
    sys.path.insert(0, HERE)
    import server_cgi_check
    os.environ['ASAN_OPTIONS'] = env['ASAN_OPTIONS']
    if not server_cgi_check.check(server):
        ok = False

    found = reports(folder)
    for name, summary in found:
        print('  REPORT  %s: %s' % (name, summary))
    if found:
        print('%d AddressSanitizer report%s in %s' % (len(found), '' if len(found) == 1 else 's', folder))
        ok = False
    print('Tests under AddressSanitizer: %s' % ('passed, no report' if ok else 'FAILED'))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
