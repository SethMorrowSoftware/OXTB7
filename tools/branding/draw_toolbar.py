#!/usr/bin/env python3
"""Draw the pictures of the OXTB7 toolbar.

  python3 tools/branding/draw_toolbar.py

The toolbar wears OXT-Beyond's modern look: the same Lucide icons, the
same slate ink and the same violet for a button that is on, drawn as
OXT-Beyond's revmenubar.livecodescript draws them (mbIconPaths and
mbIconSvg there; its light colours, since the 7 engine has no dark
appearance). OXT-Beyond draws them at run time with its SVG compiler,
which the 7 engine does not have, so here they are drawn once, as PNG
files, each at 28 px and at 56 px ("@extra-high"), which the 7 engine
picks by itself on a screen of twice the density.

Writes ide/Tools/Toolset/resources/toolbar/<item>[-<state>][@extra-high].png,
<state> one of hilited, depressed, hilited-depressed, disabled, and
divide.png, the line between groups of buttons. The toolbar library
(ide/Tools/Toolset/libraries/oxtbtoolbar.livecodescript) points the
toolbar's buttons at them when the IDE starts.

The icons are Lucide's (lucide-static 0.469.0), under the ISC licence
that LICENSE in that folder carries.

Needs CairoSVG (python3 -m pip install cairosvg); only this step needs
it. The tests read the committed PNG files.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(REPO, 'ide', 'Tools', 'Toolset', 'resources', 'toolbar')

BOX = 28              # the picture, in points (OXT-Beyond's kMbIconBox)
DIVIDER = (2, 41)     # the divider's width and height

# OXT-Beyond's mbColor, light
COLOR = {
    'bg': (241, 245, 249),
    'ink': (15, 23, 42),
    'icon': (71, 85, 105),
    'line': (203, 213, 225),
    'press': (226, 232, 240),
    'hilite': (237, 233, 254),
    'hilitePress': (221, 214, 254),
    'hiliteLine': (124, 58, 237),
}

# OXT-Beyond's mbIconPaths: the inside of each 24 x 24 Lucide <svg>
PATHS = {
    'inspector': "<line x1='21' x2='14' y1='4' y2='4'/><line x1='10' x2='3' y1='4' y2='4'/>"
                 "<line x1='21' x2='12' y1='12' y2='12'/><line x1='8' x2='3' y1='12' y2='12'/>"
                 "<line x1='21' x2='16' y1='20' y2='20'/><line x1='12' x2='3' y1='20' y2='20'/>"
                 "<line x1='14' x2='14' y1='2' y2='6'/><line x1='8' x2='8' y1='10' y2='14'/>"
                 "<line x1='16' x2='16' y1='18' y2='22'/>",
    'code': "<path d='m18 16 4-4-4-4'/><path d='m6 8-4 4 4 4'/><path d='m14.5 4-5 16'/>",
    'message-box': "<path d='m7 11 2-2-2-2'/><path d='M11 13h4'/>"
                   "<rect width='18' height='18' x='3' y='3' rx='2' ry='2'/>",
    'group': "<path d='M3 7V5c0-1.1.9-2 2-2h2'/><path d='M17 3h2c1.1 0 2 .9 2 2v2'/>"
             "<path d='M21 17v2c0 1.1-.9 2-2 2h-2'/><path d='M7 21H5c-1.1 0-2-.9-2-2v-2'/>"
             "<rect width='7' height='5' x='7' y='7' rx='1'/><rect width='7' height='5' x='10' y='12' rx='1'/>",
    'ungroup': "<rect width='8' height='6' x='5' y='4' rx='1'/><rect width='8' height='6' x='11' y='14' rx='1'/>",
    'edit-group': "<path d='M12 3H5a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7'/>"
                  "<path d='M18.375 2.625a1 1 0 0 1 3 3l-9.013 9.014a2 2 0 0 1-.853.505l-2.873.84a.5.5 0 0 1-.62-.62l"
                  ".84-2.873a2 2 0 0 1 .506-.852z'/>",
    'select-grouped': "<path d='M12.034 12.681a.498.498 0 0 1 .647-.647l9 3.5a.5.5 0 0 1-.033.943l-3.444 1.068a1 1 0 0 0"
                      "-.66.66l-1.067 3.443a.5.5 0 0 1-.943.033z'/><path d='M21 11V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v14a2 2 0 0 "
                      "0 2 2h6'/>",
    'messages': "<path d='M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z'/>",
    'messages-off': "<path d='M21 15V5a2 2 0 0 0-2-2H9'/><path d='m2 2 20 20'/>"
                    "<path d='M3.6 3.6c-.4.3-.6.8-.6 1.4v16l4-4h10'/>",
    'errors': "<path d='m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3'/>"
              "<path d='M12 9v4'/><path d='M12 17h.01'/>",
    'sample-stacks': "<path d='M12.83 2.18a2 2 0 0 0-1.66 0L2.6 6.08a1 1 0 0 0 0 1.83l8.58 3.91a2 2 0 0 0 1.66 0l8.58"
                     "-3.9a1 1 0 0 0 0-1.83z'/><path d='M2 12a1 1 0 0 0 .58.91l8.6 3.91a2 2 0 0 0 1.65 0l8.58-3.9A1 1 0 0 0 "
                     "22 12'/><path d='M2 17a1 1 0 0 0 .58.91l8.6 3.91a2 2 0 0 0 1.65 0l8.58-3.9A1 1 0 0 0 22 17'/>",
    'tutorials': "<path d='M21.42 10.922a1 1 0 0 0-.019-1.838L12.83 5.18a2 2 0 0 0-1.66 0L2.6 9.08a1 1 0 0 0 0 "
                 "1.832l8.57 3.908a2 2 0 0 0 1.66 0z'/><path d='M22 10v6'/><path d='M6 12.5V16a6 3 0 0 0 12 0v-3.5'/>",
    'resources': "<path d='M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 "
                 "1.3 1.5 1.5 2.5'/><path d='M9 18h6'/><path d='M10 22h4'/>",
    'dictionary': "<path d='M4 19.5v-15A2.5 2.5 0 0 1 6.5 2H19a1 1 0 0 1 1 1v18a1 1 0 0 1-1 1H6.5a1 1 0 0 1 0-5H20'/>"
                  "<path d='m8 13 4-7 4 7'/><path d='M9.1 11h5.7'/>",
    'test': "<polygon points='6 3 20 12 6 21 6 3'/>",
}

# the toolbar's items; a toggle (on or off) has a "hilited" picture
ITEMS = ['inspector', 'code', 'message-box', 'group', 'edit-group', 'select-grouped',
         'messages', 'errors', 'dictionary', 'resources', 'sample-stacks', 'tutorials', 'test']
TOGGLES = {'group', 'select-grouped', 'messages', 'errors'}
STATES = ['', 'depressed', 'disabled']
TOGGLE_STATES = ['hilited', 'hilited-depressed']


def hexc(c):
    return '#%02x%02x%02x' % c


def faded(c):
    """a third of the way to the window's colour: a disabled icon"""
    bg = COLOR['bg']
    return tuple(int(round(c[i] * 0.35 + bg[i] * 0.65)) for i in range(3))


def icon_svg(item, state):
    """OXT-Beyond's mbIconSvg: the icon 20 points square in the middle of
    28, on a square with round corners when pressed or on. Group's hilited
    picture is Ungroup, an action, so it looks as a button that is not on."""
    hilited = state in ('hilited', 'hilited-depressed')
    pressed = state in ('depressed', 'hilited-depressed')
    paths = PATHS[item]
    if hilited and item == 'group':
        paths = PATHS['ungroup']
        hilited = False
    if hilited and item == 'messages':
        paths = PATHS['messages-off']
    back = None
    if state == 'disabled':
        ink = faded(COLOR['icon'])
    elif hilited:
        ink = COLOR['hiliteLine']
        back = COLOR['hilitePress'] if pressed else COLOR['hilite']
    elif pressed:
        ink, back = COLOR['ink'], COLOR['press']
    else:
        ink = COLOR['icon']
    if back is not None:
        paths = ("<rect x='-4.8' y='-4.8' width='33.6' height='33.6' rx='8.4' fill='%s' stroke='none'/>"
                 % hexc(back)) + paths
    return ("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='-4.8 -4.8 33.6 33.6' "
            "fill='none' stroke='%s' stroke-width='2.2' stroke-linecap='round' stroke-linejoin='round'>%s</svg>"
            % (BOX, BOX, hexc(ink), paths))


def divider_svg():
    w, h = DIVIDER
    return ("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 2 41'>"
            "<line x1='1' x2='1' y1='8' y2='33' stroke='%s' stroke-width='1'/></svg>"
            % (w, h, hexc(COLOR['line'])))


def pictures():
    """(file name, svg, width, height) of every picture at 1x"""
    out = []
    for item in ITEMS:
        states = STATES + (TOGGLE_STATES if item in TOGGLES else [])
        for state in states:
            name = item + ('-' + state if state else '')
            out.append((name, icon_svg(item, state), BOX, BOX))
    out.append(('divide', divider_svg(), DIVIDER[0], DIVIDER[1]))
    return out


def main():
    import cairosvg
    os.makedirs(OUT, exist_ok=True)
    for name, svg, w, h in pictures():
        for suffix, scale in (('', 1), ('@extra-high', 2)):
            cairosvg.svg2png(bytestring=svg.encode('ascii'), write_to=os.path.join(OUT, name + suffix + '.png'),
                             output_width=w * scale, output_height=h * scale)
    print('wrote %d pictures to %s' % (2 * len(pictures()), os.path.relpath(OUT, REPO)))


if __name__ == '__main__':
    sys.exit(main())
