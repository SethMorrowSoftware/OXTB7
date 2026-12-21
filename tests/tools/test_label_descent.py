"""A button's one line of words is not cut off at the bottom.

LiveCode 7.1.4 places a button's label for a font that goes 2 pixels below
its baseline (engine/src/buttondraw.cpp, MCButton::draw: "fascent +
fdescent - 2"). Linux's fonts go further, so in a check box or radio
button no taller than its words, which is how the IDE lays them out (the
Inspector's are 14 pixels high), the tails of g, p and y were cut off:
"Live Resizing", "Purge stack on close", "Don't search", "Preview selected
image". OXTB7 moves a one-line label up by as much as it would be cut,
while its top stays inside the button. A label that fits is drawn where it
was, so every button that drew its words whole draws them the same.

The engine-run check is the screenshot tour's (tools/ci/ui-tour.livecodescript,
tourDescentCheck): each check box and radio button of every window it
pictures, light and dark, is drawn as tall as it is and 20 pixels taller,
and the pixels of its words counted. With OXTB7 7.4.4's released engine
it finds 14 check boxes of the Inspector cut on Linux, in 20 places; with
this one, none, in every window. The -ui engine has no fonts to measure
(its fontNames is empty), so no tests/ide script can run this check.
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def code(path):
    """C++ without its comments, its blanks made one space"""
    with open(os.path.join(ROOT, path), 'rb') as f:
        text = f.read().decode('utf-8')
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    text = re.sub(r'//[^\n]*', '', text)
    return re.sub(r'\s+', ' ', text)


class LabelDescent(unittest.TestCase):
    def setUp(self):
        self.src = code(os.path.join('engine', 'src', 'buttondraw.cpp'))

    def test_a_one_line_label_that_would_be_cut_moves_up(self):
        self.assertIn(
            'if (nlines == 1) { int32_t t_cut, t_room; '
            't_cut = (sy + fdescent) - (t_content_rect . y + t_content_rect . height); '
            't_room = (sy - fascent) - t_content_rect . y; '
            'if (t_cut > 0 && t_room > 0) sy -= MCMin(t_cut, t_room); } '
            'uint2 starty = sy;', self.src)

    def test_it_is_placed_as_before_first(self):
        # the line is placed as LiveCode 7.1.4 places it, and by the icon
        # (iconGravity none), before it is moved
        place = self.src.index('int2 sy = centery - (nlines * fheight >> 1) + fascent + fdescent - 2;')
        icon = self.src.index('sy = shadowrect.y + shadowrect.height - bottommargin - theight + fascent - fdescent - 1;')
        moved = self.src.index('sy -= MCMin(t_cut, t_room);')
        self.assertLess(place, icon)
        self.assertLess(icon, moved)

    def test_only_here(self):
        # once, and only in a button's label
        self.assertEqual(self.src.count('MCMin(t_cut, t_room)'), 1)
        for other in ('field.cpp', 'fielddraw.cpp', 'paragraf.cpp', 'line.cpp'):
            path = os.path.join('engine', 'src', other)
            if os.path.exists(os.path.join(ROOT, path)):
                self.assertNotIn('t_cut', code(path), other)


if __name__ == '__main__':
    unittest.main()
