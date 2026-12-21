"""The script error window's words in a dark IDE.

The window (palettes/reverrordisplay.rev) coloured the newest error black
and, 20 seconds later (revLineColors), dark grey as an older one. In a
dark desktop its field is the theme's dark grey, and both were all but
unreadable once the error was no longer selected. Both colours now come
from its oxtbErrorWords: black and dark grey while the desktop is light,
as before, and the theme's words and a lighter grey while it is dark
(patch_stacks.py, errordisplay-words and errordisplay-line-colours).

The engine-run check is tests/ide/dark-mode.livecodescript, run by
tools/ci/ide_checks.py: the colours in a light and a dark desktop.
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
STACK = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'palettes', 'reverrordisplay.rev')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'branding'))
import patch_stacks  # noqa: E402

PAIRS = [('errordisplay-words.old.txt', 'errordisplay-words.new.txt'),
         ('errordisplay-line-colours.old.txt', 'errordisplay-line-colours.new.txt')]


def script(name):
    return patch_stacks.read(os.path.join(patch_stacks.HERE, 'scripts', name))


def lines(data):
    return [line for line in data.decode('ascii').split('\n') if line.strip()]


class ErrorWords(unittest.TestCase):

    def setUp(self):
        with open(STACK, 'rb') as f:
            self.data = f.read()

    def test_the_changes_are_listed_and_made(self):
        self.assertEqual(patch_stacks.REGIONS['palettes/reverrordisplay.rev'], PAIRS)
        for old_name, new_name in PAIRS:
            old, new = script(old_name), script(new_name)
            made = patch_stacks.padded(old, new)
            self.assertEqual(len(made), len(old))
            # (assertTrue: a failing assertIn would print the whole stack)
            self.assertTrue(made in self.data, new_name)
            self.assertFalse(old in self.data, old_name)

    def test_a_light_ide_keeps_its_colours(self):
        new = script('errordisplay-line-colours.new.txt').decode('ascii')
        self.assertIn('function oxtbErrorWords pOlder\n'
                      '   if the systemAppearance is not "dark" then\n'
                      '      if pOlder then return "64,64,64"\n'
                      '      return "black"\n'
                      '   end if\n', new)
        # the colours it gave before
        self.assertIn('set the textColor of line 1 to 5 of fld "error" to "black"',
                      script('errordisplay-words.old.txt').decode('ascii'))
        self.assertIn('set the textColor of line tLineStart to tLineStart+5 of fld "error" to "64,64,64"',
                      script('errordisplay-line-colours.old.txt').decode('ascii'))

    def test_a_dark_ide_gives_words_that_read(self):
        new = script('errordisplay-line-colours.new.txt').decode('ascii')
        self.assertIn('   if pOlder then return "150,150,150"\n'
                      '   return empty\n'
                      'end oxtbErrorWords', new)

    def test_both_colours_come_from_it(self):
        self.assertIn('   set the textColor of line 1 to 5 of fld "error" to oxtbErrorWords(false)',
                      lines(script('errordisplay-words.new.txt')))
        self.assertIn('   set the textColor of line tLineStart to tLineStart+5 of fld "error" to oxtbErrorWords(true)',
                      lines(script('errordisplay-line-colours.new.txt')))
        # no other colour is given to the field's words in the window's
        # script (the stack also keeps an old coloured copy of its script,
        # as HTML, which nothing runs)
        for colour in (b'fld "error" to "black"', b'fld "error" to 64,64,64', b'fld "error" to "64,64,64"'):
            self.assertFalse(colour in self.data, colour)

    def test_nothing_else_changes(self):
        old, new = lines(script('errordisplay-words.old.txt')), lines(script('errordisplay-words.new.txt'))
        # a colour the next lines always replaced (the newest five lines
        # are set black whatever the branch)
        self.assertEqual([line for line in old if line not in new],
                         ['      set the textColor of line 1 to 5 of fld "error" to 64,64,64',
                          '   set the textColor of line 1 to 5 of fld "error" to "black"'])
        self.assertEqual([line for line in new if line not in old],
                         ['   set the textColor of line 1 to 5 of fld "error" to oxtbErrorWords(false)'])
        old, new = lines(script('errordisplay-line-colours.old.txt')), lines(script('errordisplay-line-colours.new.txt'))
        code = [line for line in old if not line.lstrip().startswith(('--', '#'))]
        self.assertEqual(code, ['   set the textColor of line tLineStart to tLineStart+5 of fld "error" to "64,64,64"',
                                '   set the imageSource of char 1 of line tLineStart of fld "error" to 202697',
                                'end revLineColors'])
        self.assertEqual(new[1:3], code[1:])


if __name__ == '__main__':
    unittest.main()
