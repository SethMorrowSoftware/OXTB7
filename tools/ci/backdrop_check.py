#!/usr/bin/env python3
# Copyright (C) 2026 OXTB7 contributors.
#
# This file is part of OXTB7.
#
# OXTB7 is free software; you can redistribute it and/or modify it under
# the terms of the GNU General Public License v3 as published by the Free
# Software Foundation.
#
# OXTB7 is distributed in the hope that it will be useful, but WITHOUT ANY
# WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
# FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more
# details.
#
# You should have received a copy of the GNU General Public License
# along with OXTB7.  If not see <http://www.gnu.org/licenses/>.

"""Check on Linux that the backdrop is not a full screen window.

  python tools/ci/backdrop_check.py --engine FILE [--log FILE]

The backdrop was put up as a full screen window. Openbox, the window manager
of LXDE and DietPi, keeps such a window above the task bar and above the
other windows of its program while one of its windows has the keyboard: the
backdrop went over the task bar when its colour was changed, and with a
dialog open every stack was behind it (LittleNemo on the forum, on a
Raspberry Pi Zero, 2026-12-29, p28022). It is an ordinary window now, below
all others, that covers the first monitor and a pixel more at each edge of the
screen (engine/src/lnxdcs.cpp, placebackdrop): a window without a border that is
exactly as large as a monitor is taken for a full screen one as well.

The standalone engine runs tools/ci/backdrop-check.livecodescript on an Xvfb
screen of its own, with no window manager, and this script reads the
backdrop's place, size and _NET_WM_STATE from the screen: when it is first
set, after its colour is changed, and when it is taken away and set again.

Needs Xvfb and libX11. Exit status 0 when every check passed, 1 otherwise.
Only the Python 3 standard library is used.
"""

import argparse
import ctypes
import os
import shutil
import subprocess
import sys
import tempfile
import time

import palette_above_check as pac

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, 'backdrop-check.livecodescript')
WIDTH, HEIGHT = 1280, 800
VIEWABLE = 2

STEPS = ('set', 'another colour', 'taken away', 'set again')
COVERS = (-1, -1, WIDTH + 2, HEIGHT + 2)


class WindowAttributes(ctypes.Structure):
    _fields_ = [('x', ctypes.c_int), ('y', ctypes.c_int), ('width', ctypes.c_int), ('height', ctypes.c_int),
                ('border_width', ctypes.c_int), ('depth', ctypes.c_int), ('visual', ctypes.c_void_p),
                ('root', ctypes.c_ulong), ('c_class', ctypes.c_int), ('bit_gravity', ctypes.c_int),
                ('win_gravity', ctypes.c_int), ('backing_store', ctypes.c_int), ('backing_planes', ctypes.c_ulong),
                ('backing_pixel', ctypes.c_ulong), ('save_under', ctypes.c_int), ('colormap', ctypes.c_ulong),
                ('map_installed', ctypes.c_int), ('map_state', ctypes.c_int), ('pad', ctypes.c_long * 8)]


class Screen(pac.Screen):
    """The X screen, read as a window manager would."""

    def __init__(self, display):
        super().__init__(display)
        x, ulong, ptr, cint = self.x, ctypes.c_ulong, ctypes.c_void_p, ctypes.c_int
        x.XQueryTree.argtypes = [ptr, ulong, ctypes.POINTER(ulong), ctypes.POINTER(ulong),
                                 ctypes.POINTER(ctypes.POINTER(ulong)), ctypes.POINTER(ctypes.c_uint)]
        x.XGetWindowAttributes.argtypes = [ptr, ulong, ctypes.POINTER(WindowAttributes)]
        x.XGetWindowProperty.argtypes = [ptr, ulong, ulong, ctypes.c_long, ctypes.c_long, cint, ulong,
                                         ctypes.POINTER(ulong), ctypes.POINTER(cint), ctypes.POINTER(ulong),
                                         ctypes.POINTER(ulong), ctypes.POINTER(ctypes.POINTER(ulong))]
        x.XGetAtomName.restype = ctypes.c_char_p
        x.XGetAtomName.argtypes = [ptr, ulong]
        x.XFree.argtypes = [ptr]

    def windows(self):
        """The windows that show, the lowest first."""
        root, parent, count = ctypes.c_ulong(), ctypes.c_ulong(), ctypes.c_uint()
        children = ctypes.POINTER(ctypes.c_ulong)()
        self.x.XQueryTree(self.d, self.root, ctypes.byref(root), ctypes.byref(parent),
                          ctypes.byref(children), ctypes.byref(count))
        found = []
        for i in range(count.value):
            a = WindowAttributes()
            if self.x.XGetWindowAttributes(self.d, children[i], ctypes.byref(a)) and a.map_state == VIEWABLE:
                found.append((children[i], (a.x, a.y, a.width, a.height)))
        if children:
            self.x.XFree(children)
        return found

    def states(self, window):
        """Its _NET_WM_STATE, as names without that word."""
        kind, form, count, left = ctypes.c_ulong(), ctypes.c_int(), ctypes.c_ulong(), ctypes.c_ulong()
        data = ctypes.POINTER(ctypes.c_ulong)()
        self.x.XGetWindowProperty(self.d, window, self.atom('_NET_WM_STATE'), 0, 64, 0, pac.ATOM,
                                  ctypes.byref(kind), ctypes.byref(form), ctypes.byref(count),
                                  ctypes.byref(left), ctypes.byref(data))
        names = [self.x.XGetAtomName(self.d, data[i]).decode() for i in range(count.value)]
        if data:
            self.x.XFree(data)
        return sorted(name.replace('_NET_WM_STATE_', '') for name in names)


def backdrop_of(windows, stacks):
    """The window that is no stack's: (its place and size, whether all the
    stacks are above it), None when there is none. windows: (window, rect),
    the lowest first."""
    order = [w for w, _ in windows]
    others = [(w, rect) for w, rect in windows if w not in stacks and rect[2] >= 100 and rect[3] >= 100]
    if not others:
        return None
    window, rect = others[0]
    return window, rect, all(s in order and order.index(s) > order.index(window) for s in stacks)


def run(engine):
    """What was seen, by step: None, or (rect, states, stacks above it)"""
    work = tempfile.mkdtemp(prefix='oxt-backdrop-')
    display = next(':%d' % n for n in range(91, 140) if not os.path.exists('/tmp/.X%d-lock' % n))
    env = dict(os.environ, DISPLAY=display, OXT_BDC_DIR=work)
    env.pop('WAYLAND_DISPLAY', None)
    log_file, do_file = os.path.join(work, 'log.txt'), os.path.join(work, 'do')
    xvfb = subprocess.Popen(['Xvfb', display, '-screen', '0', '%dx%dx24' % (WIDTH, HEIGHT), '-nolisten', 'tcp'],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    screen = child = None
    seen = {}
    try:
        pac.wait_for(lambda: os.path.exists('/tmp/.X11-unix/X' + display[1:]))
        time.sleep(0.5)
        screen = Screen(display)
        child = subprocess.Popen([engine, SCRIPT], cwd=work, env=env,
                                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        def line():
            try:
                with open(log_file, encoding='utf-8', errors='replace') as f:
                    return f.read().strip()
            except OSError:
                return ''
        pac.wait_for(line, 60)
        parts = line().split()
        if len(parts) != 3 or parts[0] != 'WINDOWS':
            seen['error'] = line() or 'the engine wrote nothing'
            return seen
        stacks = [int(p) for p in parts[1:]]

        def do(what):
            with open(do_file + '.new', 'w') as f:
                f.write(what)
            os.replace(do_file + '.new', do_file)
            return pac.wait_for(lambda: not os.path.exists(do_file))

        for step in STEPS:
            if not do(step):
                seen['error'] = 'the engine did not do "%s"' % step
                return seen
            time.sleep(0.7)
            found = backdrop_of(screen.windows(), stacks)
            seen[step] = found and (found[1], screen.states(found[0]), found[2])
        with open(do_file, 'w') as f:
            f.write('quit')
        return seen
    finally:
        if child is not None:
            try:
                child.wait(5)
            except subprocess.TimeoutExpired:
                child.kill()
                child.wait()
        if screen is not None:
            screen.close()
        xvfb.terminate()
        try:
            xvfb.wait(10)
        except subprocess.TimeoutExpired:
            xvfb.kill()
        shutil.rmtree(work, ignore_errors=True)


def judge(seen):
    """(ok, what, detail) for each check"""
    if 'error' in seen:
        return [(False, 'the script opened its windows', seen['error'])]
    results = []
    for step in STEPS:
        saw = seen.get(step)
        if step == 'taken away':
            results.append((saw is None, 'taken away: no backdrop shows', 'it was %r' % (saw,)))
            continue
        rect, states, below = saw or (None, [], False)
        results += [
            (rect == COVERS, '%s: the backdrop covers the screen and a pixel more on each side' % step,
             'its place and size were %r' % (rect,)),
            (saw is not None and 'FULLSCREEN' not in states, '%s: it is not a full screen window' % step,
             'its states were %r' % (states,)),
            ('BELOW' in states, '%s: it asks to be below all others' % step, 'its states were %r' % (states,)),
            (below, '%s: the stacks are above it' % step, 'they were not'),
        ]
    return results


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--engine', required=True, help='the standalone engine to run')
    ap.add_argument('--log', help='write the results to this file too')
    args = ap.parse_args(argv)

    if not sys.platform.startswith('linux'):
        pac.log('The backdrop check is for Linux only')
        return 0
    if shutil.which('Xvfb') is None:
        pac.log('Missing: Xvfb')
        return 1

    results = judge(run(os.path.abspath(args.engine)))
    out = ['%s %s%s' % ('PASS' if ok else 'FAIL', what, '' if ok else ': ' + detail)
           for ok, what, detail in results]
    for line in out:
        pac.log(line)
        if line.startswith('FAIL') and os.environ.get('GITHUB_ACTIONS'):
            pac.log('::error::backdrop check: %s' % line[5:])
    if args.log:
        os.makedirs(os.path.dirname(os.path.abspath(args.log)), exist_ok=True)
        with open(args.log, 'w', encoding='utf-8') as f:
            f.write('\n'.join(out) + '\n')
    return 0 if all(ok for ok, _, _ in results) else 1


if __name__ == '__main__':
    sys.exit(main())
