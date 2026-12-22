#!/usr/bin/env python3
"""What macOS itself knows about an engine that crashed or stopped, printed
where a CI log can show it.

    python3 tools/ci/mac_diagnose.py crashes [--minutes N] [--names A,B]
    python3 tools/ci/mac_diagnose.py sample <process name>

"crashes" prints the crash reports macOS wrote in the last N minutes
(~/Library/Logs/DiagnosticReports, *.ips and *.crash) for the programs
named (default: the engines of a build): what ended each, and the stack of
the thread that crashed. "sample" prints where every thread of each running
process of that name is (/usr/bin/sample, a second of it), for one that
does not come back.

The macOS checks of the build run on a machine nobody can sit at, and the
artifacts with more cannot always be fetched: a crash said "signal 11" and
a stop said "the time limit", and no more. Both commands print nothing to
act on, and exit 0, on a system that is not macOS.
"""

import argparse
import glob
import json
import os
import subprocess
import sys
import time

REPORTS = os.path.join('~', 'Library', 'Logs', 'DiagnosticReports')
SYSTEM_REPORTS = '/Library/Logs/DiagnosticReports'
# the engines of a build, as their processes are named
ENGINES = ('oxtb7', 'Standalone-Community', 'Server-Community', 'server-community', 'Installer')
# how many frames of the crashed thread are printed
FRAMES = 45
# how many lines of a sample are printed for each process
SAMPLE_LINES = 90


def recent_reports(folder, minutes, names, now=None):
    """The crash reports in folder not older than minutes whose file name
    starts with one of names, oldest first"""
    now = time.time() if now is None else now
    found = []
    for path in glob.glob(os.path.join(folder, '*.ips')) + glob.glob(os.path.join(folder, '*.crash')):
        base = os.path.basename(path)
        if not any(base.lower().startswith(name.lower()) for name in names):
            continue
        try:
            changed = os.path.getmtime(path)
        except OSError:
            continue
        if now - changed <= minutes * 60:
            found.append((changed, path))
    return [path for changed, path in sorted(found)]


def read_ips(text):
    """An .ips report is a line of JSON (what the report is of) and then a
    JSON document (the report); (header, report), either {} when it does
    not read as one"""
    first, _, rest = text.partition('\n')
    try:
        header = json.loads(first)
    except ValueError:
        return {}, {}
    try:
        return header, json.loads(rest)
    except ValueError:
        return header, {}


def frame_line(frame, images):
    """One frame of a stack: its symbol with the offset in it, or the image
    and the offset in that"""
    image = {}
    index = frame.get('imageIndex')
    if isinstance(index, int) and 0 <= index < len(images):
        image = images[index]
    name = image.get('name', '?')
    if frame.get('symbol'):
        where = '%s + %s' % (frame['symbol'], frame.get('symbolLocation', 0))
    else:
        where = '0x%x' % frame.get('imageOffset', 0)
    source = ''
    if frame.get('sourceFile'):
        source = ' (%s:%s)' % (frame['sourceFile'], frame.get('sourceLine', '?'))
    return '%s  %s%s' % (name, where, source)


def describe_ips(header, report, frames=FRAMES):
    """The lines to print for one .ips report"""
    out = []
    exception = report.get('exception', {})
    out.append('%s %s: %s %s%s' % (
        header.get('app_name', report.get('procName', '?')), header.get('app_version', ''),
        exception.get('type', '?'), exception.get('signal', ''),
        ' (%s)' % exception['subtype'] if exception.get('subtype') else ''))
    if report.get('termination', {}).get('indicator'):
        out.append('  ended by: %s' % report['termination']['indicator'])
    images = report.get('usedImages', [])
    threads = report.get('threads', [])
    crashed = [t for t in threads if t.get('triggered')]
    if not crashed and isinstance(report.get('faultingThread'), int) and report['faultingThread'] < len(threads):
        crashed = [threads[report['faultingThread']]]
    for thread in crashed:
        out.append('  the thread that crashed%s:' % (' (%s)' % thread['queue'] if thread.get('queue') else ''))
        for number, frame in enumerate(thread.get('frames', [])[:frames]):
            out.append('  %3d  %s' % (number, frame_line(frame, images)))
    if not crashed:
        out.append('  (the report names no thread that crashed)')
    return out


def describe_crash_text(text, frames=FRAMES):
    """The lines to print for a report of the older, plain text kind: its
    head down to the exception, and the crashed thread's stack"""
    lines = text.splitlines()
    out = [l for l in lines[:40] if l.startswith(('Process:', 'Version:', 'Exception Type:', 'Exception Codes:',
                                                  'Termination', 'Crashed Thread:'))]
    for at, line in enumerate(lines):
        if line.startswith('Thread') and 'Crashed' in line:
            out.append('  ' + line)
            for frame in lines[at + 1:at + 1 + frames]:
                if not frame.strip():
                    break
                out.append('  ' + frame)
            break
    return out


def describe(path):
    try:
        with open(path, encoding='utf-8', errors='replace') as f:
            text = f.read()
    except OSError as e:
        return ['could not read %s: %s' % (path, e)]
    if path.endswith('.ips'):
        header, report = read_ips(text)
        if report:
            return describe_ips(header, report)
        # not the JSON kind after all: its first lines are better than nothing
        return text.splitlines()[:60]
    return describe_crash_text(text)


def crashes(minutes, names, folder=None):
    """Prints the recent crash reports; how many there were"""
    folders = [os.path.expanduser(REPORTS), SYSTEM_REPORTS] if folder is None else [folder]
    paths = []
    for folder in folders:
        paths += recent_reports(folder, minutes, names)
    if not paths:
        print('no crash report of %s in the last %d minutes' % (', '.join(names), minutes))
        # what is there instead, so that a report under another name shows
        for folder in folders:
            try:
                there = sorted(os.listdir(folder))
            except OSError as e:
                there = ['(cannot be listed: %s)' % e]
            print('%s holds %d: %s' % (folder, len(there), ', '.join(there[:30]) or 'nothing'))
        return 0
    for path in paths:
        print('--- %s' % os.path.basename(path))
        for line in describe(path):
            print(line)
    return len(paths)


def pids_named(name):
    try:
        got = subprocess.run(['pgrep', '-x', name], capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.TimeoutExpired):
        return []
    return [int(p) for p in got.stdout.split() if p.isdigit()]


def sample(name, lines=SAMPLE_LINES):
    """Prints where each running process of that name is; how many there
    were. (A second of /usr/bin/sample, which needs no rights for a process
    of the same user.)"""
    if sys.platform != 'darwin':
        return 0
    pids = pids_named(name)
    for pid in pids:
        print('--- where process %d (%s) is' % (pid, name))
        try:
            got = subprocess.run(['sample', str(pid), '1', '-mayDie'], capture_output=True, text=True, timeout=180)
            text = got.stdout or got.stderr
        except (OSError, subprocess.TimeoutExpired) as e:
            text = 'sample could not look at it: %s' % e
        for line in call_graph(text)[:lines]:
            print(line)
    if not pids:
        print('no process named %s is running' % name)
    return len(pids)


def call_graph(text):
    """The call graph of a sample's output (the part that says where the
    threads are), or all of it when it has none"""
    lines = text.splitlines()
    for at, line in enumerate(lines):
        if line.startswith('Call graph:'):
            end = len(lines)
            for stop in range(at + 1, len(lines)):
                if lines[stop].startswith(('Total number in stack', 'Binary Images:')):
                    end = stop
                    break
            return [l for l in lines[at:end] if l.strip()]
    return [l for l in lines if l.strip()]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    sub = ap.add_subparsers(dest='what', required=True)
    c = sub.add_parser('crashes')
    c.add_argument('--minutes', type=int, default=120)
    c.add_argument('--names', default=','.join(ENGINES))
    s = sub.add_parser('sample')
    s.add_argument('name')
    args = ap.parse_args(argv)
    if sys.platform != 'darwin':
        print('not macOS: nothing to look at')
        return 0
    if args.what == 'crashes':
        crashes(args.minutes, [n for n in args.names.split(',') if n])
    else:
        sample(args.name)
    return 0


if __name__ == '__main__':
    sys.exit(main())
