#!/usr/bin/env python3
"""Put the name OXTB7 where the IDE's binary stacks show OXT Lite 7's.

  python3 tools/branding/patch_stacks.py          change the stacks
  python3 tools/branding/patch_stacks.py --check  fail if one is not changed

Each change replaces text with text of the same length, inside a script
or a label, so no length stored in the stack file moves and nothing else
in the file changes: the stacks open as before, in every engine that
opened them before. Each replacement must be found exactly as often as
PATCHES says (or already done), so a stack that has changed in another way
stops the script instead of being changed blindly.

Left as they were, on purpose: the name of the preferences file and the
tools log (home.rev's kProductName, "OXTL"), the "My OXTL" folder, the
executable's name (oxtl7) and the stacks' own names, which scripts and
users' existing files depend on.

What a script can see: the IDE's menu bar window is titled "OXTB7 <version>"
(it was "OXTL7 <version>"), and Preferences' labels, tooltips and two
messages say OXTB where they said OXTL. Nothing a user's stack reads or sets changes.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
PALETTES = os.path.join(REPO, 'ide', 'Tools', 'Toolset', 'palettes')

# stack file -> [(old, new, count)]
PATCHES = {
    'revmenubar.rev': [
        # revMenubar's title: "OXTL7 7.4.2"
        (b'put "OXTL7" into tTitle', b'put "OXTB7" into tTitle', 1),
    ],
    'revpreferencesgui.rev': [
        # Preferences: labels, tooltips and two messages that name the IDE
        (b"OXTL's own windows", b"OXTB's own windows", 3),
        (b'Contextual menus work in oxtl7 windows', b'Contextual menus work in OXTB7 windows', 1),
        (b'OXTL UI ', b'OXTB UI ', 2),
        (b'Name of OXTL property', b'Name of OXTB property', 1),
        (b'"OXTL must be restarted', b'"OXTB must be restarted', 1),
        (b'"Restart OXTL ', b'"Restart OXTB ', 1),
        (b', OXTL needs to know', b', OXTB needs to know', 4),
    ],
}


def patch(data, changes, name):
    for old, new, count in changes:
        if len(old) != len(new):
            raise SystemExit('%s: %r and %r differ in length' % (name, old, new))
        found, done = data.count(old), data.count(new)
        if found == count:
            data = data.replace(old, new)
        elif not (found == 0 and done == count):
            raise SystemExit('%s: expected %d of %r (or of %r), found %d and %d'
                             % (name, count, old, new, found, done))
    return data


def main(argv):
    check = '--check' in argv
    stale = []
    for name, changes in PATCHES.items():
        path = os.path.join(PALETTES, name)
        with open(path, 'rb') as f:
            data = f.read()
        new = patch(data, changes, name)
        if len(new) != len(data):
            raise SystemExit('%s: the size changed' % name)
        if new != data:
            if check:
                stale.append(name)
            else:
                with open(path, 'wb') as f:
                    f.write(new)
                print('changed %s' % name)
    if stale:
        print('not rebranded: %s (run tools/branding/patch_stacks.py)' % ', '.join(stale))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
