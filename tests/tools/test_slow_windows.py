"""The two windows that a small computer was slow to open, the Dictionary and
the Script Editor (tools/ide_fixes/fix_stacks.py says what was slow), and the
two ways that fix_stacks.py changes them: several handlers of one script that
share its length (SHARED), and leftovers taken out of a stack file (CUTS).

What the windows show is checked with the engine: tests/ide/dict-keywords and
tests/ide/script-editor-panes, and the tour's steps dictionary and
script-editor-lines (tools/ci/ui-tour.livecodescript). These are the checks
that need no engine.
"""
import hashlib
import os
import re
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOLSET = os.path.join(ROOT, 'ide', 'Tools', 'Toolset')
DOCUMENTATION = os.path.join(ROOT, 'ide', 'Tools', 'Documentation')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ide_fixes'))
import fix_stacks  # noqa: E402

GROUPS = [(name, group) for name, groups in fix_stacks.SHARED.items() for group in groups]


def stack(name):
    with open(os.path.join(TOOLSET, name), 'rb') as f:
        return f.read()


def text(*parts):
    with open(os.path.join(ROOT, *parts), encoding='utf-8') as f:
        return f.read()


class SharedHandlers(unittest.TestCase):
    """The handlers in scripts/<group>.old.txt and .new.txt"""

    def test_a_group_keeps_the_length_of_its_script(self):
        for name, group in GROUPS:
            changes = fix_stacks.shared_changes(group)
            self.assertGreater(len(changes), 1, group)
            self.assertEqual(sum(len(old) for old, _ in changes), sum(len(new) for _, new in changes), group)

    def test_each_stack_file_has_them(self):
        for name in fix_stacks.SHARED:
            data = stack(name)
            for group in fix_stacks.SHARED[name]:
                for old, new in fix_stacks.shared_changes(group):
                    self.assertEqual(data.count(old), 0, (group, old[:60]))
                    if new:
                        self.assertEqual(data.count(new), 1, (group, new[:60]))

    def test_a_new_handler_ends_as_it_begins(self):
        opens = re.compile(rb'(?m)^(?:private )?(?:on|command|function|getprop|setprop) (\w+)', re.I)
        ends = re.compile(rb'(?m)^end (\w+)', re.I)
        for name, group in GROUPS:
            for _, new in fix_stacks.shared_changes(group):
                names = opens.findall(new)
                # (one that begins inside a handler, in the data grid's behavior, has neither)
                self.assertEqual(names, ends.findall(new)[:len(names)], (group, new[:60]))

    def test_the_new_text_is_ascii(self):
        # the scripts in a stack file are not UTF-8
        for name, group in GROUPS:
            for old, new in fix_stacks.shared_changes(group):
                self.assertEqual(set(re.findall(rb'[^\x00-\x7f]', new)) - set(re.findall(rb'[^\x00-\x7f]', old)), set(),
                                 (group, new[:60]))

    def group_of(self, old, new):
        texts = {'old': fix_stacks.BETWEEN.join(old) + b'\n', 'new': fix_stacks.BETWEEN.join(new) + b'\n'}
        return mock.patch.object(fix_stacks.patch_stacks, 'read', lambda path: texts[path.split('.')[-2]])

    OLD = [b'on one\n   beep 1000\nend one', b'-- put the old way back\n-- if it is asked for', b'on two\n   beep\nend two']
    NEW = [b'on one\n   beep 1000\n   beep\n   beep\nend one', b'', b'on two\nend two']

    def script(self, handlers):
        return b'\x00\x04before\n' + b'\n\n'.join(handlers) + b'\nafter\x00'

    def test_one_handler_can_take_the_room_that_another_leaves(self):
        with self.group_of(self.OLD, self.NEW):
            changes = fix_stacks.shared_changes('a')
        before = self.script(self.OLD)
        after = fix_stacks.patch_shared(before, changes, 'a')
        self.assertEqual(len(after), len(before))
        self.assertIn(self.NEW[0] + b'\n\n\n\non two\n  --', after)
        self.assertTrue(after.endswith(b' \nend two\nafter\x00'))
        # and once more changes nothing
        self.assertEqual(fix_stacks.patch_shared(after, changes, 'a'), after)

    def test_what_does_not_fit_is_refused(self):
        with self.group_of(self.OLD, [self.NEW[0] + b' ' * 80] + self.NEW[1:]):
            with self.assertRaises(SystemExit):
                fix_stacks.shared_changes('a')
        with self.group_of(self.OLD, self.NEW[:2]):
            with self.assertRaises(SystemExit):
                fix_stacks.shared_changes('a')

    def test_a_script_that_changed_in_another_way_is_refused(self):
        with self.group_of(self.OLD, self.NEW):
            changes = fix_stacks.shared_changes('a')
        after = fix_stacks.patch_shared(self.script(self.OLD), changes, 'a')
        for data in (self.script(self.OLD[:2]), self.script([self.OLD[0] + b' '] + self.OLD[2:]),
                     self.script(self.OLD) + self.script(self.OLD), after.replace(b'beep 1000', b'beep 1001')):
            with self.assertRaises(SystemExit):
                fix_stacks.patch_shared(data, changes, 'a')

    def test_handlers_of_two_scripts_are_refused(self):
        # each script has its own length
        with self.group_of(self.OLD, self.NEW):
            changes = fix_stacks.shared_changes('a')
        with self.assertRaises(SystemExit):
            fix_stacks.patch_shared(self.script(self.OLD[:2]) + self.script(self.OLD[2:]), changes, 'a')


class Leftovers(unittest.TestCase):
    LEFT = b'an object that the window makes anew'
    WHAT = ('the leftover', b'\x01mark', b'an object', b'\x02next', len(LEFT), hashlib.sha256(LEFT).hexdigest())

    def cut(self, data):
        return fix_stacks.cut(data, *self.WHAT, name='a')

    def test_a_leftover_is_taken_out_once(self):
        after = self.cut(b'head\x01mark' + self.LEFT + b'\x02next tail')
        self.assertEqual(after, b'head\x01mark\x02next tail')
        self.assertEqual(self.cut(after), after)

    def test_one_that_has_changed_is_refused(self):
        for data in (b'head\x01mark' + self.LEFT.upper() + b'\x02next tail', b'head\x01mark' + self.LEFT + b'.\x02next',
                     b'head\x01mark' + self.LEFT.replace(b'the', b'our') + b'\x02next', b'head', b'\x01mark' + self.LEFT,
                     (b'\x01mark' + self.LEFT + b'\x02next') * 2):
            with self.assertRaises(SystemExit):
                self.cut(data)

    def test_the_stack_files_are_as_the_tool_makes_them(self):
        for name in fix_stacks.CUTS:
            data = stack(name)
            self.assertEqual(fix_stacks.fixed(data, name), data, name)


class KeywordList(unittest.TestCase):
    """Documentation/dict.keywords: the dictionary's keywords, for the Script
    Editor's documentation pane, which read the whole index for them"""

    @classmethod
    def setUpClass(cls):
        with open(os.path.join(DOCUMENTATION, 'dict.keywords'), 'rb') as f:
            cls.data = f.read()
        cls.lines = cls.data.decode('ascii').splitlines()

    def test_it_belongs_to_the_index(self):
        # the pane reads the index itself when it does not: after a change of
        # dict.index run tools/ide_fixes/dict-keywords.livecodescript
        self.assertEqual(self.lines[0], str(os.path.getsize(os.path.join(DOCUMENTATION, 'dict.index'))))

    def test_each_line_is_a_keyword_and_its_entries(self):
        words = []
        for line in self.lines[1:]:
            self.assertRegex(line, r'^[^\t]+\t[0-9]+,[a-z ]+(?:\|[0-9]+,[a-z ]+)*$')
            words.append(line.split('\t')[0])
        self.assertGreater(len(words), 2000)
        self.assertEqual(len(set(w.lower() for w in words)), len(words))
        self.assertIn('answer', words)

    def test_the_test_with_the_engine_is_there(self):
        for name in ('dict-keywords', 'script-editor-panes'):
            self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', name + '.livecodescript')), name)


class DictionaryRows(unittest.TestCase):
    """Documentation/dict.rows: the lines of the Dictionary's list, which it
    made from the whole index each time it opened"""

    @classmethod
    def setUpClass(cls):
        with open(os.path.join(DOCUMENTATION, 'dict.rows'), 'rb') as f:
            cls.data = f.read()
        cls.lines = cls.data.decode('ascii').split('\n')

    def test_it_belongs_to_the_index(self):
        # the library makes them itself when it does not: after a change of
        # dict.index run tools/ide_fixes/dict-rows.livecodescript
        self.assertEqual(self.lines[0], str(os.path.getsize(os.path.join(DOCUMENTATION, 'dict.index'))))

    def test_each_line_is_an_entry(self):
        rows = [line.split('\t') for line in self.lines[1:-1]]
        self.assertEqual(self.lines[-1], '')
        self.assertGreater(len(rows), 2000)
        self.assertEqual({len(row) for row in rows}, {21})
        for row in rows:
            self.assertRegex(row[0], r'^[0-9]+$')
            self.assertTrue(row[1] and row[2], row[:3])
        words = [row[1].lower() for row in rows]
        self.assertEqual(words, sorted(words))
        self.assertIn('answer', words)

    def test_it_has_the_keywords_of_the_other_list(self):
        with open(os.path.join(DOCUMENTATION, 'dict.keywords'), 'rb') as f:
            others = f.read().decode('ascii').splitlines()[1:]
        self.assertEqual({line.split('\t')[1].lower() for line in self.lines[1:-1]},
                         {line.split('\t')[0].lower() for line in others})

    def test_the_tests_with_the_engine_are_there(self):
        for name in ('dictionary-opening', 'dictionary-search'):
            self.assertTrue(os.path.isfile(os.path.join(ROOT, 'tests', 'ide', name + '.livecodescript')), name)


class NewScriptEditor(unittest.TestCase):
    def test_the_screen_is_locked_while_it_is_made(self):
        library = text('ide', 'Tools', 'Toolset', 'libraries', 'revbackscriptlibrary.livecodescript')
        start = library.index('command revEditScriptInNewWindow')
        body = library[start:library.index('end revEditScriptInNewWindow', start)]
        lines = [line.strip() for line in body.split('\n') if not line.strip().startswith('#')]
        self.assertEqual((lines.count('lock screen'), lines.count('unlock screen')), (1, 1))
        locked = lines[lines.index('lock screen'):lines.index('unlock screen')]
        self.assertIn('clone invisible revScriptEditorTemplate() as tNewEditorName', locked)
        self.assertIn('send "revSESetCurrentObject pObject" to tEditor in 0 milliseconds', locked)
        # nothing leaves the handler with the screen locked
        self.assertNotRegex('\n'.join(locked), r'\b(?:exit|return|pass|throw)\b')


if __name__ == '__main__':
    unittest.main()
