#!/usr/bin/env python3
"""Pictures of the IDE's own windows, light and dark, and a look at each.

    python3 tools/ci/ui_tour.py OXTB7-linux-x86_64 --out ide-screenshots
        [--appearance light|dark|both] [--only STEPS] [--interface-size 125|150|175|200]
        [--timeout SECONDS]
        [--dark-desktop] [--title TITLE]

<package> is a folder made by tools/package.py. On Linux it needs a display
(CI runs it under xvfb-run).

The other IDE checks run the engine with -ui, or picture only the toolbar,
the Tools palette and a few windows (ide_smoke.py --shots); none of them
opens each of the IDE's windows as a user does. This starts the package's
IDE, as a user does, on a user's first start, and names
tools/ci/ui-tour.livecodescript on its command line; the IDE opens it once
it has started, and it opens the windows one by one, pictures each and
looks through it (see the script for which, and how).

A first start: each run has a home folder of its own, and the IDE's
preferences are set aside while it runs and put back after. The IDE does
not keep them under $HOME: on Linux and the BSDs it reads "~" as the home
folder the system has for the user (getpwuid), so a window kept as the
last run left it (the Resource Center showed the page the light run had
closed it on, in the dark run and in every run after).

Dark is the IDE in a dark desktop, as ide_smoke.py makes one: on Linux a
dark GTK 2 theme and a gsettings that says the desktop prefers dark; on
Windows and macOS, with --dark-desktop (CI), the user's own setting turned
to dark for the run and put back after.

Written to <out>:

    <appearance>/shots/NN-<window>.png   the pictures
    <appearance>/tour.txt                 the tour's lines
    index.html                            each window light and dark side by
                                          side, with what the look found
    summary.md                            for the job summary (added to
                                          $GITHUB_STEP_SUMMARY when set)

The tour fails, exit status 1, when it did not get to its end, a step
failed, the IDE had a script error, or it found words of LiveCode's or OXT
Lite's, words that do not fit, a list's selected line whose words do not
read on its hilite, an icon that does not show on what it is drawn on, or
words that do not stand out from what they are drawn on, that
tools/ci/ui-tour-baseline.txt does not list. A finding of the
baseline no longer found is printed, to be taken out of it. Only the Python 3 standard library is used.
"""

import argparse
import base64
import contextlib
import html
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
SCRIPT = os.path.join(HERE, 'ui-tour.livecodescript')
BASELINE = os.path.join(HERE, 'ui-tour-baseline.txt')
sys.path.insert(0, HERE)
import ide_smoke  # noqa: E402

APPEARANCES = ('light', 'dark')


def parse_log(text):
    """The tour's lines, sorted: a dict of
    started, done (bools), steps [(name, ok, error)], errors [text],
    shots [(file, stack, title)], brand [(shot, where, word, words)],
    fit [(shot, where, what)], read [(shot, where, what)],
    icon [(shot, where, what)], ink [(shot, where, what)], info [text]"""
    run = {'started': False, 'done': False, 'steps': [], 'errors': [], 'shots': [],
           'brand': [], 'fit': [], 'read': [], 'icon': [], 'ink': [], 'info': []}
    for line in text.replace('\r\n', '\n').replace('\r', '\n').split('\n'):
        word, _, rest = line.partition(' ')
        if word == 'STARTED':
            run['started'] = True
        elif word == 'DONE':
            run['done'] = True
        elif word == 'STEP':
            name, _, result = rest.partition(' ')
            ok = result == 'ok'
            run['steps'].append((name, ok, '' if ok else result.partition(' ')[2]))
        elif word == 'ERROR':
            run['errors'].append(rest)
        elif word == 'SHOT':
            fields = rest.split('\t')
            run['shots'].append(tuple((fields + ['', '', ''])[:3]))
        elif word == 'BRAND':
            fields = rest.split('\t')
            run['brand'].append(tuple((fields + ['', '', '', ''])[:4]))
        elif word in ('FIT', 'READ', 'ICON', 'INK'):
            fields = rest.split('\t')
            run[word.lower()].append(tuple((fields + ['', '', ''])[:3]))
        elif word == 'INFO':
            run['info'].append(rest)
    return run


def platform_name(platform=None):
    """linux, windows or macos: what a FIT of the baseline is found on"""
    platform = platform or sys.platform
    if platform.startswith('win'):
        return 'windows'
    if platform == 'darwin':
        return 'macos'
    return re.sub(r'\d+$', '', platform)


def findings(run, platform=None):
    """What the look found, as the baseline lists it, tab-separated:
    "BRAND <shot> <where> <word>", "FIT <platform> <shot> <where>",
    "READ <platform> <shot> <where>", "ICON <platform> <shot> <where>" and
    "INK <platform> <shot> <where>".
    Words that do not fit depend on the platform's fonts, and the pixels a
    FIT names on their sizes, so a FIT is of one platform and its pixels
    are not part of it; how a selected line is drawn depends on the
    platform's theme, so a READ is too, and what a window's icons are
    drawn on also, so an ICON is, and an INK"""
    found = ['BRAND\t%s\t%s\t%s' % b[:3] for b in run['brand']]
    found += ['FIT\t%s\t%s\t%s' % ((platform_name(platform),) + f[:2]) for f in run['fit']]
    found += ['READ\t%s\t%s\t%s' % ((platform_name(platform),) + r[:2]) for r in run['read']]
    found += ['ICON\t%s\t%s\t%s' % ((platform_name(platform),) + i[:2]) for i in run['icon']]
    found += ['INK\t%s\t%s\t%s' % ((platform_name(platform),) + i[:2]) for i in run['ink']]
    return list(dict.fromkeys(found))


def details(run, platform=None):
    """{finding: what was found}, for the FITs, READs, ICONs and INKs of a
    run: what a finding not in the baseline is, said where the run is read
    (a CI log), as its key leaves it out"""
    out = {}
    for kind in ('fit', 'read', 'icon', 'ink'):
        for f in run[kind]:
            key = '%s\t%s\t%s\t%s' % ((kind.upper(), platform_name(platform)) + f[:2])
            if f[2] and key not in out:
                out[key] = f[2]
    return out


def font_matches(names=('Helvetica', 'sans-serif'), platform=None):
    """On Linux, the font fontconfig gives each name the IDE's words are
    drawn in: what a run's FITs were measured with, which differs from one
    machine to the next ("Helvetica: LiberationSans-Regular.ttf: ...")"""
    if platform_name(platform) != 'linux' or not shutil.which('fc-match'):
        return []
    out = []
    for name in names:
        try:
            got = subprocess.run(['fc-match', name], capture_output=True, text=True, timeout=20).stdout.strip()
        except (OSError, subprocess.SubprocessError):
            continue
        if got:
            out.append('%s: %s' % (name, got))
    return out


def read_baseline(path=BASELINE):
    with open(path, encoding='utf-8') as f:
        return [line.rstrip('\r\n') for line in f if line.strip() and not line.startswith('#')]


# the kinds of finding that are of one platform: the baseline names it
PLATFORM_KINDS = ('FIT\t', 'READ\t', 'ICON\t', 'INK\t')


def compare(found, allowed, platform=None):
    """(new, gone): the findings not in the baseline, and the baseline's
    that are no longer found (of the baseline's FITs, READs, ICONs and
    INKs, only this platform's)"""
    here = platform_name(platform)
    mine = [a for a in allowed if not a.startswith(PLATFORM_KINDS) or a.split('\t')[1] == here]
    return ([f for f in found if f not in allowed], [a for a in mine if a not in found])


def problems(run, appearance):
    """What makes a run fail, other than findings"""
    out = []
    if not run['started']:
        out.append('%s: the tour never started' % appearance)
    elif not run['done']:
        out.append('%s: the tour did not get to its end (last step: %s)%s'
                   % (appearance, run['steps'][-1][0] if run['steps'] else 'none',
                      '; ' + run['ended'] if run.get('ended') else ''))
    for name, ok, error in run['steps']:
        if not ok:
            out.append('%s: step %s failed: %s' % (appearance, name, error))
    for error in run['errors']:
        out.append('%s: script error in the IDE: %s' % (appearance, error))
    return out


def tour_env(work, appearance, out_dir, only, size=None):
    """The environment the IDE runs the tour in"""
    home = os.path.join(work, 'home-' + appearance)
    os.makedirs(home, exist_ok=True)
    shots = os.path.join(out_dir, 'shots')
    os.makedirs(shots, exist_ok=True)
    env = dict(os.environ, HOME=home,
               OXTB7_TOUR_OUT=shots.replace('\\', '/'),
               OXTB7_TOUR_LOG=os.path.join(out_dir, 'tour.txt').replace('\\', '/'),
               OXTB7_TOUR_ONLY=only or '',
               OXTB7_TOUR_SIZE=str(size or ''),
               OXTB7_TOUR_WORK=home.replace('\\', '/'))
    if appearance == 'dark' and sys.platform.startswith(ide_smoke.X11_PLATFORMS):
        gtkrc = os.path.join(work, 'dark-gtkrc')
        with open(gtkrc, 'w', newline='\n') as f:
            f.write(ide_smoke.DARK_GTKRC)
        env['GTK2_RC_FILES'] = gtkrc
        fake = os.path.join(work, 'fake-bin')
        os.makedirs(fake, exist_ok=True)
        with open(os.path.join(fake, 'gsettings'), 'w', newline='\n') as f:
            f.write("#!/bin/sh\necho \"'prefer-dark'\"\n")
        os.chmod(os.path.join(fake, 'gsettings'), 0o755)
        env['PATH'] = fake + os.pathsep + env.get('PATH', '')
    return env


def preferences_folder():
    """The folder the IDE keeps its preferences in (home.rev's
    revInternal__SetupPaths), or None"""
    if sys.platform == 'win32':
        appdata = os.environ.get('APPDATA')
        return os.path.join(appdata, 'RunRev', 'Preferences') if appdata else None
    if sys.platform == 'darwin':
        return os.path.join(os.path.expanduser('~'), 'Library', 'Preferences', 'RunRev')
    # "~" as the engine reads it: the system's home folder for the user,
    # whatever $HOME says
    import pwd
    return os.path.join(pwd.getpwuid(os.getuid()).pw_dir, '.runrev', 'preferences')


@contextlib.contextmanager
def first_start(folder):
    """The IDE's preferences folder set aside while the block runs, so that
    the IDE starts as it does the first time; then the user's put back, and
    the run's thrown away. Set aside beside itself, so that a run that is
    killed leaves it there to be found."""
    if not folder:
        yield
        return
    kept = folder + '.oxtb7-ui-tour-kept'
    if os.path.exists(kept):
        raise RuntimeError('%s is there from a tour that did not finish: put it back '
                           'as %s (or delete it) and run the tour again' % (kept, folder))
    had = os.path.exists(folder)
    if had:
        os.rename(folder, kept)
    try:
        yield
    finally:
        if os.path.isdir(folder):
            shutil.rmtree(folder, ignore_errors=True)
        if had:
            os.rename(kept, folder)


def run_tour(package, appearance, out_dir, only, timeout, work, dark_desktop=False, size=None):
    """Runs the tour once, from a first start; its lines, parsed"""
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir)
    env = tour_env(work, appearance, out_dir, only, size)
    log = env['OXTB7_TOUR_LOG']
    ide = ide_smoke.ide_paths(package)[0]
    with first_start(preferences_folder()):
        if appearance == 'dark' and dark_desktop and sys.platform in ('darwin', 'win32'):
            with ide_smoke.dark_desktop():
                return run_ide(ide, package, env, log, out_dir, timeout)
        return run_ide(ide, package, env, log, out_dir, timeout)


# On macOS the IDE is started under lldb where lldb can start a program
# (LLDB_PROBE), so that when the IDE crashes the tour's report has every
# thread's stack: the runners keep no crash report to read afterwards.
# Signals the engine uses for its own work pass straight through.
LLDB_QUIET = 'process handle -s false -n false -p true SIGCHLD SIGALRM SIGPIPE SIGUSR1 SIGUSR2 SIGWINCH'
LLDB_MARK = 'stop reason = '
LLDB_LINES = 220
_lldb = []


def find_lldb():
    """lldb's path where it is there and starts a program (macOS); else ''"""
    if _lldb:
        return _lldb[0]
    found = ''
    if sys.platform == 'darwin':
        lldb = shutil.which('lldb')
        if lldb:
            try:
                got = subprocess.run([lldb, '--batch', '-o', 'run', '--', '/usr/bin/true'],
                                     capture_output=True, text=True, timeout=120)
                if 'exited with status = 0' in got.stdout + got.stderr:
                    found = lldb
            except (OSError, subprocess.TimeoutExpired):
                pass
    _lldb.append(found)
    return found


def lldb_command(lldb, ide, script):
    return [lldb, '--batch', '-o', LLDB_QUIET, '-o', 'run',
            '-k', 'thread backtrace all', '-k', 'kill', '-k', 'quit', '--', ide, script]


def stop_for_stacks(proc, pids, wait=120):
    """Sends SIGABRT to the processes lldb started (the IDE) and waits for
    lldb to write the stacks and go; whether it went in that time"""
    for pid in pids:
        try:
            os.kill(pid, signal.SIGABRT)
        except OSError:
            pass
    try:
        proc.wait(timeout=wait)
    except subprocess.TimeoutExpired:
        return False
    return True


def lldb_outcome(text):
    """From what lldb printed: (the IDE's exit status, or -11 for a stop
    lldb reported, or None when it says neither; the stop and the stacks)"""
    at = text.find(LLDB_MARK)
    if at >= 0:
        start = text.rfind('\n', 0, at) + 1
        lines = text[start:].splitlines()
        if len(lines) > LLDB_LINES:
            lines = lines[:LLDB_LINES] + ['... (%d more lines)' % (len(lines) - LLDB_LINES)]
        return -11, '\n'.join(lines)
    ended = re.findall(r'exited with status = (-?\d+)', text)
    return (int(ended[-1]), '') if ended else (None, '')


def run_ide(ide, package, env, log, out_dir, timeout):
    """Starts the IDE with the tour, waits for the tour's DONE (or the
    timeout, or the IDE's end) and ends the IDE; the tour's lines, parsed"""
    lldb = find_lldb()
    cmd = lldb_command(lldb, ide, SCRIPT) if lldb else [ide, SCRIPT]
    with open(os.path.join(out_dir, 'ide.log'), 'wb') as ide_log:
        proc = subprocess.Popen(cmd, cwd=package, env=env, stdout=ide_log, stdin=subprocess.DEVNULL,
                                stderr=subprocess.STDOUT, start_new_session=(os.name == 'posix'))
        end = time.time() + timeout
        text = ''
        while time.time() < end and proc.poll() is None:
            time.sleep(1)
            if os.path.isfile(log):
                with open(log, encoding='utf-8', errors='replace') as f:
                    text = f.read()
                if '\nDONE' in '\n' + text:
                    break
        took = time.time() - (end - timeout)
        status = proc.poll()
        where = ''
        if status is None and lldb and '\nDONE' not in '\n' + text:
            # still there with the tour not at its end, under lldb (which
            # `sample` cannot look into: it timed out on such an IDE): the
            # IDE is sent SIGABRT, lldb stops on it and writes every
            # thread's stack, as it does for a crash, then ends the IDE
            import lcs_tests
            stop_for_stacks(proc, lcs_tests.descendants(proc.pid))
        elif status is None and sys.platform == 'darwin' and '\nDONE' not in '\n' + text:
            # still there with the tour not at its end: where it is
            # (mac_diagnose.sample), before it is ended
            import io
            import mac_diagnose
            said = io.StringIO()
            with contextlib.redirect_stdout(said):
                mac_diagnose.sample(os.path.basename(ide))
            where = said.getvalue().rstrip()
        if proc.poll() is not None and status is None:
            # (lldb ended it after the stop above: nothing is left to end)
            pass
        elif status is None:
            if os.name == 'posix':
                # (under lldb the IDE is not in lldb's process group)
                import lcs_tests
                started = lcs_tests.descendants(proc.pid) if lldb else []
                os.killpg(proc.pid, signal.SIGKILL)
                for pid in started:
                    try:
                        os.kill(pid, signal.SIGKILL)
                    except OSError:
                        pass
            else:
                proc.kill()
            proc.wait()
    if lldb:
        with open(os.path.join(out_dir, 'ide.log'), encoding='utf-8', errors='replace') as f:
            said, stacks = lldb_outcome(f.read())
        if status is not None and said is not None:
            status = said
        if stacks:
            where = (where + '\n' if where else '') + '--- lldb, where the IDE stopped\n' + stacks
    if os.path.isfile(log):
        with open(log, encoding='utf-8', errors='replace') as f:
            text = f.read()
    run = parse_log(text)
    run['ended'] = how_it_ended(status, took, timeout, os.path.join(out_dir, 'ide.log'))
    if where:
        print('%s\n' % where)
    return run


def how_it_ended(status, took, timeout, ide_log):
    """For a tour that did not get to its end: whether the IDE went away by
    itself (and with what exit status: a negative one is the signal that
    ended it) or was still there at the time limit, and the last of what it
    printed. Where the pictures cannot be fetched this is all there is."""
    if status is None:
        what = 'the IDE was still running after %d s' % took
        if took >= timeout:
            what += ' (the time limit)'
    elif status < 0:
        what = 'the IDE was ended by signal %d after %d s' % (-status, took)
    else:
        what = 'the IDE ended with exit status %d after %d s' % (status, took)
    tail = []
    try:
        with open(ide_log, encoding='utf-8', errors='replace') as f:
            tail = [line.strip() for line in f.read().splitlines() if line.strip()][-3:]
    except OSError:
        pass
    if tail:
        what += '; it last printed: ' + ' / '.join(line[:200] for line in tail)
    return what


def shot_name(file):
    """The window a picture is of: its file less its number"""
    return re.sub(r'^\d+-', '', os.path.splitext(file)[0])


def write_page(out, runs, title):
    """index.html: each window light and dark side by side, with what the
    look found in it"""
    names, by = [], {}
    for appearance, run in runs.items():
        for file, stack, window_title in run['shots']:
            name = shot_name(file)
            if name not in by:
                names.append(name)
                by[name] = {}
            by[name][appearance] = (file, stack, window_title)
    rows = []
    for name in names:
        cells = []
        for appearance in runs:
            if appearance in by[name]:
                file, stack, window_title = by[name][appearance]
                src = '%s/shots/%s' % (appearance, file)
                cells.append('<td><a href="%s"><img src="%s" alt="%s, %s"></a></td>'
                             % (html.escape(src), html.escape(src), html.escape(name), appearance))
            else:
                cells.append('<td class="none">(not pictured)</td>')
        notes = []
        for appearance, run in runs.items():
            for shot, where, word, words in run['brand']:
                if shot == name:
                    notes.append('%s: %s says &ldquo;%s&rdquo;: %s' % (appearance, html.escape(where),
                                                                     html.escape(word), html.escape(words)))
            for shot, where, what in run['fit'] + run['read'] + run['icon'] + run['ink']:
                if shot == name:
                    notes.append('%s: %s: %s' % (appearance, html.escape(where), html.escape(what)))
        window = next(iter(by[name].values()))
        rows.append('<tr><th colspan="%d"><h2>%s</h2><p>%s (%s)</p>%s</th></tr><tr>%s</tr>'
                    % (len(runs), html.escape(name), html.escape(window[2]), html.escape(window[1]),
                       ''.join('<p class="note">%s</p>' % n for n in sorted(set(notes))),
                       ''.join(cells)))
    head = ''.join('<th>%s</th>' % a for a in runs)
    page = ('<!DOCTYPE html>\n<html><head><meta charset="utf-8"><title>%s</title><style>'
            'body{font-family:sans-serif;margin:24px;color:#1e293b}'
            'table{border-collapse:collapse}td,th{vertical-align:top;padding:8px;text-align:left}'
            'img{max-width:620px;border:1px solid #cbd5e1}h2{margin:16px 0 0;font-size:18px}'
            'th p{margin:2px 0;font-weight:normal;color:#475569}'
            '.note{color:#b45309}.none{color:#94a3b8}'
            '</style></head><body><h1>%s</h1><table><tr>%s</tr>%s</table></body></html>\n'
            % (html.escape(title), html.escape(title), head, ''.join(rows)))
    with open(os.path.join(out, 'index.html'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(page)


def summary(runs, new, gone, trouble, found=None, fonts=()):
    """The run in Markdown: its steps, then what is new (with what was
    found, from found, a details() dict) and what is gone, then the fonts"""
    found = found or {}
    lines = []
    for appearance, run in runs.items():
        steps = run['steps']
        lines.append('- %s: %d of %d steps, %d pictures, %d script errors%s'
                     % (appearance, sum(1 for s in steps if s[1]), len(steps), len(run['shots']),
                        len(run['errors']), '' if run['done'] else ', did not finish'))
    if trouble or new:
        lines.append('')
        lines += ['- %s' % t for t in trouble]
        lines += ['- not in the baseline: `%s`%s' % (n.replace('\t', ' | '), ': ' + found[n] if n in found else '')
                  for n in new]
    if gone:
        lines.append('')
        lines += ['- no longer found (take it out of the baseline): `%s`' % g.replace('\t', ' | ')
                  for g in gone]
    if fonts:
        lines.append('')
        lines += ['- font for %s' % f for f in fonts]
    return '\n'.join(lines) + '\n'


def pictures_of(new, runs, out):
    """[(appearance/shot, file)]: the pictures of the windows that the
    findings of new are in, each once, in the order of new, for each
    appearance whose run found it"""
    seen, pictures = set(), []
    for finding in new:
        parts = finding.split('\t')
        if parts[0] + '\t' not in PLATFORM_KINDS:
            continue
        for appearance, run in runs.items():
            name = '%s/%s' % (appearance, parts[2])
            path = os.path.join(out, appearance, 'shots', parts[2] + '.png')
            if finding in findings(run) and name not in seen and os.path.isfile(path):
                seen.add(name)
                pictures.append((name, path))
    return pictures


# how many base64 characters of a picture go on a line of the log
PICTURE_LINE = 4000


def print_picture(name, path):
    """A picture in the log: "PICTURE <name> <n> <base64>" lines, n from 0,
    then "PICTURE <name> END", in a group that a log folds"""
    with open(path, 'rb') as f:
        text = base64.b64encode(f.read()).decode('ascii')
    print('::group::picture %s' % name)
    for n, at in enumerate(range(0, len(text), PICTURE_LINE)):
        print('PICTURE %s %d %s' % (name, n, text[at:at + PICTURE_LINE]))
    print('PICTURE %s END' % name)
    print('::endgroup::')


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('package')
    parser.add_argument('--out', required=True)
    parser.add_argument('--appearance', choices=('light', 'dark', 'both'), default='both')
    parser.add_argument('--only', default='')
    # (Linux: every window at that Interface size, as Preferences sets it)
    parser.add_argument('--interface-size', type=int, choices=(125, 150, 175, 200))
    parser.add_argument('--timeout', type=int, default=600)
    parser.add_argument('--title', default='OXTB7 IDE windows')
    parser.add_argument('--log-pictures', type=int, default=0, metavar='N',
                        help='print up to N pictures of windows with a finding not in the '
                             'baseline, as base64, where the log is all that can be read')
    parser.add_argument('--dark-desktop', action='store_true',
                        help='on Windows and macOS, turn the desktop dark for the dark run')
    args = parser.parse_args(argv)
    package = os.path.abspath(args.package)
    out = os.path.abspath(args.out)
    os.makedirs(out, exist_ok=True)
    appearances = APPEARANCES if args.appearance == 'both' else (args.appearance,)
    runs = {}
    work = tempfile.mkdtemp(prefix='oxtb7-ui-tour-')
    try:
        for appearance in appearances:
            runs[appearance] = run_tour(package, appearance, os.path.join(out, appearance),
                                        args.only, args.timeout, work, args.dark_desktop,
                                        args.interface_size)
    finally:
        shutil.rmtree(work, ignore_errors=True)
    trouble = []
    found = []
    what = {}
    for appearance, run in runs.items():
        trouble += problems(run, appearance)
        found += [f for f in findings(run) if f not in found]
        what = dict(details(run), **what)
    new, gone = compare(found, read_baseline())
    if args.only:
        gone = []  # a part of the tour finds a part of the baseline
    write_page(out, runs, args.title)
    text = summary(runs, new, gone, trouble, what, font_matches())
    with open(os.path.join(out, 'summary.md'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('### %s\n\n' % args.title + text)
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as f:
            f.write('### %s\n\n' % args.title + text + '\n')
    print(text)
    for t in trouble:
        print('::error title=IDE tour::%s' % t)
    for n in new:
        print('::error title=IDE tour finding not in the baseline::%s%s'
              % (n.replace('\t', ' | '), ': ' + what[n] if n in what else ''))
    for g in gone:
        print('no longer found, take it out of %s: %s' % (os.path.relpath(BASELINE, REPO), g.replace('\t', ' | ')))
    for name, path in pictures_of(new, runs, out)[:args.log_pictures]:
        print_picture(name, path)
    return 1 if trouble or new else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
