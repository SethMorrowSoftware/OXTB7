#!/usr/bin/env python3
"""Fix bugs in the IDE's binary stacks that came with OXT Lite 7.

  python3 tools/ide_fixes/fix_stacks.py          change the stacks
  python3 tools/ide_fixes/fix_stacks.py --check  fail if one is not changed

Each fix replaces a whole handler, the way tools/branding/patch_stacks.py
does (its patch() and padded() are used here): the new handler is padded
to the old one's length with a comment line of spaces just above its
"end", so no length stored in the stack file moves and nothing else in the
file changes. A stack that has changed in another way stops the script
instead of being changed blindly. The old and the new handler are in
scripts/, so a review reads the change as text. Where a script has more to
change than one handler has room for, several of its handlers share the
script's length (SHARED), and objects a window only threw away are taken
out of its file (CUTS).

The bugs, all from OXT Lite 7 (7.4.1), imported in 3464cd7:

  - Application Overview, Cards and Controls: the right-click menu of the
    controls list did nothing at all. Lite 7 added "Export to file..." to
    it with an "if" that has no "end if", so the button's script does not
    compile and none of its items (Property Inspector, Edit Script, Cut,
    Copy, Paste, Clear, Refresh) ran. The missing "end if" is added.
  - Application Overview, the controls, audio clips and video clips menus:
    every choice was written to /tmp/mex-trace.log, and "Export to file..."
    wrote the export's result there before checking it, so the check read
    the result of that write instead: on Windows, where there is usually
    no \\tmp folder, a good export showed an error, and on macOS and Linux
    a failed export showed none. The lines that write the trace are taken
    out; nothing else in the three handlers changes.
  - Home, on Linux: the IDE's windows, and stacks that set no font of
    their own while the IDE is open, take their font from the Home stack.
    LiveCode 7.1.4 set it to Helvetica 12 on Linux; Lite 7 set DejaVu Sans
    10, which its engine drew as points at 96 dpi (13 pixels). Drawn at the
    size asked for, as LiveCode draws it again, that is 10 pixel text, so
    Home is Helvetica 12 again, as in LiveCode. Two spaces after the font's
    name keep the script's length. Windows and macOS are unchanged.

  - Project Browser, in a dark IDE: each row's lines (the two down its
    left edge and the one under it) stayed the light greys the stack was
    saved with, so every row was boxed in white. The browser colours its
    rows as it opens (reColorObjectList, sent by reColorStack), but only
    their words and the pills of their script lines; a row's own reColor,
    which names its lines, is sent by nothing, and asks for colours the
    light table of ideColorGet does not have. reColorObjectList colours
    the three lines too, from colours both tables have ("border",
    "border_hilite" and "border_muted"): the light ones are the greys the
    rows were saved with, so a light IDE draws them as before. For the
    room, it names each row once, shortens "graphic", "field" and
    "backgroundColor", leaves out the lock of the screen its one caller
    holds already, and sets the script lines' words once (it set them
    twice, to two colours that are the same in both tables).
  - Project Browser: while its window was resized, each step laid out all
    50 rows of its list again, though only what fits the new height
    changes (resizeList), and each step ended with an error that nothing
    showed ("can't find handler"): it called its own moveStack to
    remember the window's place, which then passed that on to nothing.
    resizeStack now leaves the rows alone and remembers the place itself.
  - Application Browser, in a dark IDE: the names of its stacks, cards and
    controls are links, which Lite 7 drew in a bright blue
    ("0,180,255") while the words beside them are white; in a light IDE
    names and words are both black. They are white ("#FFFFFF", with two
    spaces after it for the length) in a dark IDE, as the words are.

  - Preferences, Script Editor: with no background colour chosen for
    the editor (or for its debug mode), the menu beside the empty swatch
    said "White", in a dark IDE too, where the editor is then dark. An
    empty colour is named "Default" (colorToName of both menus); the
    preference kept, and the menus' three choices, are as they were. The
    "break" after each "return", which never ran, makes the room.

And one addition, the way OXT-Beyond's dialogs took it (its #756):

  - Answer and Ask dialogs: their preOpenStack set the dialog's text size
    every time it opened, so a script could colour and style the words of
    a dialog but not size them (richmond62, openxtalk.org p=27801). A
    script can now set the dialogTextSize of stack "Answer Dialog" or "Ask
    Dialog" to a whole number from 6 to 72: the words take it, the buttons
    (and the Ask dialog's entry field) grow for it, and the dialog grows
    to hold them. With none set, every size and place is as before. Old
    comments of LiveCode's that said what the code says are taken out to
    make room; tests/ide/dialog-text-size.livecodescript checks both.

And two windows that were slow to open on a small computer. A user of a
Raspberry Pi Zero waited "a very, very long time" for them (LittleNemo,
openxtalk.org p=27978). On an emulated one the Dictionary took 20 seconds,
and 16 the second time; it takes 5, and 2. The Script Editor took 10, and
5; it takes 4, and 2. What they show and do is as before:

  - Dictionary: its list was made twice each time it opened, sorted up to
    five times, with a function called for each of its 2,380 entries, and
    laid out again for each of its 21 columns. It is now emptied first,
    its columns are set while it has no rows, and it is sorted and drawn
    once (updateDataview, listHasOpened; on a Mac it is still made again
    once the window is up). A column that is as it should be is left alone
    (dgColumnIsVisible, in the Dictionary's own copy of the data grid's
    behavior). The tree of categories is laid out once, not once for each
    branch that is open, and the IDE's lists and script editors are not
    told of each branch the tree deletes, unless they show the IDE's own
    stacks.
    And its search box: the entries are kept in order, so that a search
    only takes the matching ones from them; the ones to show were sorted
    at each letter, with two functions called for each entry
    (updateDataStore, dataStoreSort). The list waits until no letter was
    typed for 0.3 seconds, not 0.01, so a word typed at a normal speed is
    one search and not one for each of its letters.
  - Script Editor: a column of 3,000 line numbers was laid out again and
    again. The gutter's field holds as many as are needed so far, and its
    width comes from a few numbers as wide as the widest (fillNumbers,
    widestNumbers). The words' colours are worked out when what they come
    from has changed, not twice for each window (seColorizationEnsure). The
    list of the Variables pane is made when the pane is shown. A script is
    loaded and shown in one go (revSESetCurrentObject). The screen is locked
    while a new window is made (revEditScriptInNewWindow in
    libraries/revbackscriptlibrary.livecodescript).
  - Documentation library: to find the word at the caret, the Script
    Editor's documentation pane read and decoded the whole dictionary's
    index. It now reads the list of its keywords,
    Documentation/dict.keywords (dict-keywords.livecodescript makes it),
    and the index as before when the two don't belong together.
  - Both windows' files held objects from the last time LiveCode saved
    them, which are deleted and made anew each time the window opens: a
    tree of 36 categories in the Dictionary, 182 objects of a list of
    variables, two columns of 3,000 numbers and an old error in the Script
    Editor. They were nearly half of the first file and a third of the
    second, and each opening loaded or copied them. They are taken out
    (CUTS); the engine saves the same file when a script deletes them.

  - Dictionary, once more: on that Raspberry Pi it still took ten seconds,
    and seven the second time (p=28022). Emulated, a first opening went
    from 2.7 seconds to 1.5, one after it from 1.7 to 0.2, and closing it
    the first time from 0.9 to 0.1; a search or a category takes less than
    half of what it took.
    Its 2,380 entries, 22 values each, were read out of the array of the
    index one by one: the list is made from the lines of
    Documentation/dict.rows (dict-rows.livecodescript makes it, and the
    library makes the lines from the index when the two don't belong
    together), and an entry's values are taken from its line when it is
    drawn (updateDataStore, dataStoreGetDataOfItem). The rows, columns and
    menus of the list and the branches of the tree were deleted and made
    anew at each opening and for each search; they are kept, and shown with
    something else in them (ShowRecords and ShowFromTop of the data grid's
    copy, openTree). A branch is made when it is first to be seen.
    Drawing the list for a new number of entries or a new order is done
    once, not three times. And as the Dictionary was first moved, resized
    or closed, the library read the 8 MB of the Resource Center to ask
    whether that was minimised (stackIsIconic).

  Two bugs of the Script Editor went with it. On Linux the line numbers
  drifted away from their lines (beside line 10,500 it said 9,844): the
  height of a line comes from its font there, and the numbers' font is
  another one (initializeFonts). And when a script ran or was paused, the
  Variables pane listed every global above the script's own variables,
  though "Show Global Variables" was off: the names of the last list were
  looked up in that script, which declared them there (updateDo).
  Room was made by taking out code that LiveCode had commented out.
"""

import hashlib
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
TOOLSET = os.path.join(REPO, 'ide', 'Tools', 'Toolset')

sys.path.insert(0, os.path.join(REPO, 'tools', 'branding'))
import patch_stacks  # noqa: E402  (patch, padded, read)

# stack file (relative to Toolset) -> [(file with the old handler, file with the new one)], in scripts/;
# a third value is how many times the stack has the old handler (once, when it is left out)
REGIONS = {
    'palettes/revapplicationoverview.rev': [
        ('overview-controls-menu.old.txt', 'overview-controls-menu.new.txt'),
        ('overview-audio-menu.old.txt', 'overview-audio-menu.new.txt'),
        ('overview-video-menu.old.txt', 'overview-video-menu.new.txt'),
    ],
    'palettes/revanswerdialog.rev': [
        ('answer-dialog-open.old.txt', 'answer-dialog-open.new.txt'),
    ],
    'palettes/revaskdialog.rev': [
        ('ask-dialog-open.old.txt', 'ask-dialog-open.new.txt'),
    ],
    'palettes/revProjectBrowser.livecode': [
        ('browser-recolor-list.old.txt', 'browser-recolor-list.new.txt'),
        ('browser-resize.old.txt', 'browser-resize.new.txt'),
    ],
    'palettes/revpreferencesgui.rev': [
        ('prefs-colour-name.old.txt', 'prefs-colour-name.new.txt', 2),
    ],
    'palettes/revdictionary.rev': [
        ('dictionary-comment-viewer.old.txt', 'dictionary-comment-viewer.new.txt', 2),
    ],
}


# stack file (relative to Toolset) -> [(old, new, count)]: same-length text
EDITS = {
    'palettes/revapplicationoverview.rev': [
        (b'Color of me to "0,180,255"\n', b'Color of me to "#FFFFFF"  \n', 3),
        (b'Color of this stack to "0,180,255"\n', b'Color of this stack to "#FFFFFF"  \n', 3),
    ],
    'home.rev': [
        (b'set the textFont of stack "Home" to "DejaVu Sans"\n'
         b'         set the textSize of stack "Home" to 10\n',
         b'set the textFont of stack "Home" to "Helvetica"  \n'
         b'         set the textSize of stack "Home" to 12\n', 1),
    ],
    'palettes/revdictionary.rev': [
        (b'send "setSearch tText" to this stack in 10 milliseconds\n',
         b'send "setSearch tText" to this stack in 300 millisecs  \n', 1),
    ],
}


# stack file (relative to Toolset) -> [group]: handlers of one script each, in scripts/<group>.old.txt
# and .new.txt with a line of "=" between two of them. Each may change its length; together they keep
# the script's, with the comment line of spaces in the last. An empty new one is code that was
# commented out.
SHARED = {
    'palettes/revdictionary.rev': [
        'dictionary-stack',
        'dictionary-tree',
        'dictionary-grid',
        'dictionary-index',
    ],
    'palettes/revdocumentationlibrary.rev': [
        'documentation-library',
    ],
    'palettes/revscripteditor.rev': [
        'editor-stack',
        'editor-text',
        'editor-toolbar',
        'editor-gutter',
        'editor-window',
        'editor-variables',
    ],
}
BETWEEN = b'\n' + b'=' * 72 + b'\n'


# stack file (relative to Toolset) -> [(what, the bytes before it, its first bytes, the bytes after it,
# its size, its SHA-256)]: whole objects, or whole lines of a field, that the window deletes and makes
# anew each time it opens. A stack file keeps no place or total size of an object, so what is left is
# a file as the engine writes it.
NUMBER_1 = b"\x0b\x00\x00\x03\xea\x0c\x00\x011\r'\x00\x00\x08\x00\x05\x00\x00\x00\x02"
NUMBER_2 = b"\x0c\x00\x012\r'"
NUMBERS_2_TO_3000 = '6b1f072e07f17ddd4696018fc8458b43613c7b2b03c8080994191403848abb5d'
CUTS = {
    'palettes/revdictionary.rev': [
        ('the 36 branches of group "Tree"',
         b'\x08\x00\r1213185423929', b'\x05\x00\x08\x17\x81\x00 ', b'\x06\x0e\x00\x00\x89\xb3', 684900,
         '6c5a71fed57fb7b45aa8061d7661dd84ee8167545ee1e4cd390513a25a7cace4'),
    ],
    'palettes/revscripteditor.rev': [
        ('the numbers 2 to 3000 of field "Numbers Template"',
         b'7' + NUMBER_1, NUMBER_2, b'\n\x00\x00\xf6\xa7', 52878, NUMBERS_2_TO_3000),
        ('the numbers 2 to 3000 of field "Numbers"',
         b'4' + NUMBER_1, NUMBER_2, b'\x05\x00\x00\xf6\xa8', 52878, NUMBERS_2_TO_3000),
        ('the three controls of the pane "Documentation"',
         b'\x00\tbookmarks\x07', b'\n\x00\x00\xf7b\x00\x04View', b'\x06\x05\x00\x00\x04-\x00\x06Errors', 593,
         '2f300519dc915d3be8feb2717dcd3d8274ff45bd58f4ab049e8eb49549933767'),
        ('the error in the pane "Errors"',
         b'\x00\tbookmarks\x07', b'\x05\x00\x00\xf7\x83\x00\x00', b'\x06\x06\x05\x00\x00\xd1\xff\x00\x0eSearch Results', 12636,
         'c0f4233f97ae71d99568f9577784a2ac32cfc8820f2f120fbc8b9c1da60fea8c'),
        ('group "Tree" of the pane "Variables"',
         b'\x08\x00\r1215517104760', b'\x05\x00\x00\xf6\xab\x00\x04Tree', b'\x06\x06\x08\x00\x00\x04F\x00\x07Resizer', 554534,
         '14de51a7acfd3782bc974b5538bf20c68905d8f36d0df8cfb76e99db12dc0d51'),
    ],
}


def changes_for(name):
    changes = list(EDITS.get(name, []))
    for region in REGIONS.get(name, []):
        old = patch_stacks.read(os.path.join(HERE, 'scripts', region[0]))
        new = patch_stacks.read(os.path.join(HERE, 'scripts', region[1]))
        changes.append((old, patch_stacks.padded(old, new), region[2] if len(region) > 2 else 1))
    return changes


def shared_changes(group):
    """[(old, new)] of a group of handlers, the last new one padded for the script's length."""
    old, new = (patch_stacks.read(os.path.join(HERE, 'scripts', '%s.%s.txt' % (group, kind)))[:-1].split(BETWEEN)
                for kind in ('old', 'new'))
    if len(old) != len(new):
        raise SystemExit('%s: %d old handlers and %d new ones' % (group, len(old), len(new)))
    room = sum(map(len, old)) - sum(map(len, new))
    if room:
        new[-1] = patch_stacks.padded(b' ' * (len(new[-1]) + room), new[-1])
    return list(zip(old, new))


def patch_shared(data, changes, name):
    found = [data.count(old) for old, _ in changes]
    if not any(found) and all(data.count(new) == 1 for _, new in changes if new):
        return data
    for (old, _), count in zip(changes, found):
        if count != 1:
            raise SystemExit('%s: expected 1 of %r (or all of the new text), found %d' % (name, old[:60], count))
    places = [data.index(old) for old, _ in changes]
    if re.search(rb'[^\t\n\r -\xff]', data[min(places):max(places)]):
        raise SystemExit('%s: %r and the handlers with it are not in one script' % (name, changes[0][0][:60]))
    for old, new in changes:
        data = data.replace(old, new)
    return data


def cut(data, what, before, first, after, size, digest, name):
    if data.count(before + first) == 0 and data.count(before + after) == 1:
        return data
    start = data.find(before + first) + len(before)
    end = start + size
    if (data.count(before + first) != 1 or data[end:end + len(after)] != after
            or hashlib.sha256(data[start:end]).hexdigest() != digest):
        raise SystemExit('%s: %s has changed' % (name, what))
    return data[:start] + data[end:]


def fixed(data, name):
    """The stack file with every change made to it."""
    new = patch_stacks.patch(data, changes_for(name), name)
    for group in SHARED.get(name, []):
        new = patch_shared(new, shared_changes(group), name)
    if len(new) != len(data):
        raise SystemExit('%s: the size changed' % name)
    for what in CUTS.get(name, []):
        new = cut(new, *what, name=name)
    return new


def main(argv):
    check = '--check' in argv
    stale = []
    for name in sorted(set(REGIONS) | set(EDITS) | set(SHARED) | set(CUTS)):
        path = os.path.join(TOOLSET, name)
        with open(path, 'rb') as f:
            data = f.read()
        new = fixed(data, name)
        if new != data:
            if check:
                stale.append(name)
            else:
                with open(path, 'wb') as f:
                    f.write(new)
                print('changed %s' % name)
    if stale:
        print('not fixed: %s (run tools/ide_fixes/fix_stacks.py)' % ', '.join(stale))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
