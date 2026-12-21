#!/usr/bin/env python3
"""Draw the Start Center's pictures.

  python3 tools/branding/draw_startcenter.py

Each of the Start Center's links (libraries/oxtbhelp.livecodescript,
oxtbStartCenterLinks) shows a Lucide icon (lucide-static 0.469.0, ISC
licence, in lucide/ beside this file) in white, 20 points square, on its
button's square in the colour of the look chosen in Preferences
(oxtbAccent). LiveCode 7.1.4's pictures were its own, for links to its
site; OXTB7's links are others (a bug report, the source...).

Writes ide/Tools/Toolset/resources/startcenter/<picture>.png at the
densities draw_toolbar.py writes (1x, @extra-high and @ultra-high, which
the engine takes by itself on a denser screen) and Lucide's LICENSE.
Renders with CairoSVG or Inkscape, as draw_toolbar.py does; the tests
read the committed files.
"""

import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from draw_toolbar import REPO, svg, render_all, clear  # noqa: E402
from draw_beyond import LUCIDE, lucide_body  # noqa: E402

OUT = os.path.join(REPO, 'ide', 'Tools', 'Toolset', 'resources', 'startcenter')

# the picture (its file's name) -> the Lucide icon
ICONS = {
    'welcome': 'globe',
    'user-guide': 'book-open',
    'whats-new': 'sparkles',
    'dictionary': 'book-a',
    'updates': 'refresh-cw',
    'report-bug': 'bug',
    'forum': 'messages-square',
    'source': 'code-xml',
}

BOX = 20        # the picture, in points: the button is 30 square
INK = '#FFFFFF'  # on the look's colour, which is always dark enough
STROKE = 1.75


def icon_svg(name):
    scale = BOX / 24.0
    # Lucide draws at 24 with a stroke of 2; scaled to BOX, a stroke of
    # STROKE / scale comes out STROKE wide
    body = ('<g transform="scale(%g)" fill="none" stroke="%s" stroke-width="%g" '
            'stroke-linecap="round" stroke-linejoin="round">%s</g>'
            % (scale, INK, STROKE / scale, lucide_body(ICONS[name])))
    return svg(BOX, BOX, body)


def pictures():
    return [(name, icon_svg(name), BOX, BOX) for name in sorted(ICONS)]


def main():
    clear(OUT)
    n = render_all(pictures(), OUT)
    shutil.copy2(os.path.join(LUCIDE, 'LICENSE'), os.path.join(OUT, 'LICENSE'))
    print('wrote %d pictures to %s' % (n, os.path.relpath(OUT, REPO)))


if __name__ == '__main__':
    main()
