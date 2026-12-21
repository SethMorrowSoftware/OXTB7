#!/usr/bin/env python3
"""Run the engine checks that need a real window.

    python3 tools/ci/display_checks.py linux-x86_64-bin/standalone-community

<engine> is a standalone engine from a build folder. It needs a display
(CI runs it under xvfb-run). Each tests/display/*.livecodescript is run
with it, without -ui, so the engine opens real windows and the test can
read their pixels back from the screen: what a user sees, which a picture
the engine draws for itself (tests/ide, run with -ui and no display) does
not show. A test writes a PASS or FAIL line for each thing it checks, then
DONE, to the file $OXTB7_TEST_OUT names; any FAIL, or no DONE, fails the
check.

The exit code is 0 when everything passed. Only the Python 3 standard
library is used.
"""

import glob
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
TESTS = os.path.join(REPO, 'tests', 'display')


def judge(lines):
    """(ok, problems): a test's lines, PASS ... DONE"""
    failed = [line for line in lines if not line.startswith(('PASS', 'DONE'))]
    problems = list(failed)
    if 'DONE' not in lines:
        problems.append('the test did not finish')
    return not problems, problems


def run_test(engine, script, work, timeout=180):
    """A test's lines, read from the file it wrote"""
    name = os.path.splitext(os.path.basename(script))[0]
    out = os.path.join(work, name + '.txt')
    env = dict(os.environ, OXTB7_TEST_OUT=out)
    try:
        subprocess.run([engine, script], env=env, cwd=os.path.dirname(engine),
                       stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                       stderr=subprocess.DEVNULL, timeout=timeout)
    except subprocess.TimeoutExpired:
        pass
    if not os.path.isfile(out):
        return []
    with open(out, encoding='utf-8', errors='replace') as f:
        return [line.rstrip('\n') for line in f if line.strip()]


def main(argv):
    if len(argv) != 1:
        print(__doc__)
        return 2
    engine = os.path.abspath(argv[0])
    if not os.path.isfile(engine):
        print('no engine at %s' % engine)
        return 2
    scripts = sorted(glob.glob(os.path.join(TESTS, '*.livecodescript')))
    if not scripts:
        print('no tests in %s' % TESTS)
        return 1
    ok = True
    with tempfile.TemporaryDirectory() as work:
        for script in scripts:
            name = os.path.splitext(os.path.basename(script))[0]
            lines = run_test(engine, script, work)
            passed, problems = judge(lines)
            if passed:
                print('%s: %d passed' % (name, len(lines) - 1))
            else:
                ok = False
                print('%s: FAILED' % name)
                for line in lines:
                    print('   ' + line)
                for problem in problems:
                    print('::error title=%s::%s' % (name, problem))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
