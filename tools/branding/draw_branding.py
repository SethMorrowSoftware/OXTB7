#!/usr/bin/env python3
"""Draw the OXTB7 artwork and write every file made from it.

  python3 tools/branding/draw_branding.py

OXTB7 is the OpenXTalk 7 engine kept going by the OXT community, so its
look is OXT-Beyond's: the same "OXT" struck by lightning on a dark tile
with an orange rim, with a large "7" in place of Beyond's "BEYOND" line,
so the two are not taken for each other.
beyond-logo.svg here is a copy of OXT-Beyond's own logo
(tools/pages/games/svg-lab/beyond-logo.svg in that repository).

Writes, from the repository root:
  tools/branding/svg/*.svg              the drawings (the source)
  tools/branding/png/oxtb7-<n>.png      the icon, 16 to 1024 px: "OXT",
                                        the lightning and a large "7"
  tools/branding/png/oxtb7-63x64.png    the icon for revgeneralicons.rev's
                                        63 x 64 picture, the IDE's app icon
                                        (patch_stacks.py puts it there)
  ide/Tools/Toolset/resources/community/ideSkin/
      splash.png                        the IDE's splash (591 x 306)
      about-background.png              the About box (532 x 327)
      logo.png, logo@extra-high.png     the wordmark (201 x 54, 402 x 108)
      logo-dark.png, logo-dark@extra-high.png
                                        the same with a light "B", for the
                                        Start Center while the IDE is dark
      logo-8.png                        the logo with its words (248 x 152)
      resource-center-top.png,          the Resource Center's banner and
      resource-center-bottom.png        footer (2000 x 50 each)
  tools/branding/png/oxtb7-document-<n>.png
                                        the stack file icon, a page with the logo
  engine/rsrc/development.ico, standalone.ico, installer.ico
  engine/rsrc/LiveCode.icns, Standalone.icns, Installer.icns
                                        the icon, for Windows and macOS: the
                                        IDE, the default of a standalone the
                                        IDE builds, and the installer
  engine/rsrc/document.ico, LiveCodeDoc.icns, StandaloneDoc.icns
                                        the stack file icon
  engine/rsrc/appicon-32.png            the Linux window icon (every engine)

A standalone whose settings name its own icons still gets those; only
the default (OXT Lite 7's "OXT L7" icon before) is OXTB7's now.

Where the IDE writes over the art, the art is left plain (the tests in
tests/tools/test_branding.py hold it to that):
  splash.png: field "status" is centred at 187,267, right aligned, in the
  stack's default (black) text colour, and the splash's alpha is the
  window's shape (home.rev sets the windowShape to it), so the splash is
  opaque everywhere and light under the status line.
  about-background.png: the About box (revabout.rev) puts its fields
  "version" and "edition" (black), its credits and its icons on the
  white below and right of the logo, and takes its shape from the image,
  so it is opaque and white there, as before.

Needs CairoSVG (python3 -m pip install cairosvg) and the DejaVu Sans font;
only this drawing step needs them. The tests read the committed PNG files.
"""

import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
SKIN = os.path.join(REPO, 'ide', 'Tools', 'Toolset', 'resources', 'community', 'ideSkin')
RSRC = os.path.join(REPO, 'engine', 'rsrc')

ORANGE = '#FF7700'
INK = '#17202A'
INK_ON_DARK = '#E8ECF1'
GREY = '#5B6672'
LOGO = os.path.join(HERE, 'beyond-logo.svg')

ICON_SIZES = (16, 24, 32, 48, 64, 128, 256, 512, 1024)
SMALL_ICON_MAX = 48

# Where "OXT" and its lightning go (translate x, y and scale of Beyond's
# drawing, whose middle is 518,397 on the 1024 tile), and the "7": its
# left edge, its baseline, its size and its black outline.
LOGO_PLACE = (350, 320, 0.8)
SEVEN_X = 560
SEVEN_BASE = 930
SEVEN_SIZE = 520       # DejaVu Sans Bold: the 7 is 380 px tall, 37% of the tile
SEVEN_OUTLINE = 34


def logo_lines():
    with open(LOGO, encoding='utf-8') as f:
        lines = f.read().rstrip('\n').split('\n')
    if not lines[0].startswith('<svg ') or lines[-1] != '</svg>':
        raise SystemExit('beyond-logo.svg is not one <svg> element a line')
    for part in ('class="beyond"', 'class="tick"', 'class="arc"', '<rect class="rim"'):
        if not any(part in line for line in lines):
            raise SystemExit('beyond-logo.svg has no %s: the logo has changed, so change draw_branding.py too' % part)
    return lines


SEVEN_DEFS = ('<defs><linearGradient id="seven-flame" gradientUnits="userSpaceOnUse" x1="0" y1="%d" x2="0" y2="%d">'
              '<stop offset="0" stop-color="#FFC04D"/><stop offset="1" stop-color="#FF6A00"/></linearGradient></defs>')


def seven(x, y, size, outline):
    """A bold "7" in the logo's flame, with a black outline drawn behind it."""
    t = (f'<text x="{x}" y="{y}" font-family="DejaVu Sans" font-weight="bold" font-size="{size}" ')
    return (t + f'fill="#000" stroke="#000" stroke-width="{outline}" stroke-linejoin="round">7</text>'
            + t + 'fill="url(#seven-flame)">7</text>')


def icon():
    """"OXT" and the lightning in the upper left, and a large "7" in the
    logo's flame over the lower right: the 7 is what tells OXTB7's icon
    from OXT-Beyond's at a glance (7.4.2 had "BEYOND 7" in small letters
    on the lower line, which people took for Beyond's). The seam, the
    words, the arcs and the sparks of Beyond's logo are left out."""
    lines = logo_lines()
    keep, body = [], []
    tile_done = False
    for line in lines[1:-1]:
        if 'class="tick"' in line or 'class="beyond"' in line or 'class="arc"' in line:
            continue
        if 'fill="#FFF4B0"' in line and line.startswith('<circle cx="850"'):
            continue
        if tile_done:
            body.append(line)
        else:
            keep.append(line)
            tile_done = line.startswith('<rect class="rim"')
    return '\n'.join([lines[0]] + keep
                     + ['<g transform="translate(%d %d) scale(%g) translate(-518 -397)">' % LOGO_PLACE]
                     + body + ['</g>', SEVEN_DEFS % (SEVEN_BASE - int(SEVEN_SIZE * 0.73), SEVEN_BASE),
                               seven(SEVEN_X, SEVEN_BASE, SEVEN_SIZE, SEVEN_OUTLINE), '</svg>']) + '\n'


def icon_small():
    """The same drawing: from 16 px up, the 7 is the largest thing on it."""
    return icon()


def nested_logo(x, y, size):
    lines = icon().rstrip('\n').split('\n')
    return ('<svg x="%g" y="%g" width="%g" height="%g" viewBox="0 0 1024 1024">\n' % (x, y, size, size)
            + '\n'.join(lines[1:]) + '\n')


def svg(w, h, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'{body}</svg>\n')


def wordmark(x, y, size, fg=INK, anchor='start'):
    """"OXT" in orange, "B" in the ink colour and a "7" in orange a third
    larger, so the 7 stands out as it does on the icon. DejaVu Sans Bold:
    "OXT" is 2.268 em wide, "B" 0.762 em and "7" 0.696 em (separate
    <text>s: CairoSVG does not centre a line of <tspan>s)."""
    big = round(size * 4 / 3)
    oxt, b, seven_w = 2.268 * size, 0.762 * size, 0.696 * big
    if anchor == 'middle':
        x = x - (oxt + b + seven_w) / 2
    join = x + oxt
    return (f'<text x="{join:.1f}" y="{y}" text-anchor="end" font-family="DejaVu Sans" font-weight="bold" '
            f'font-size="{size}" fill="{ORANGE}">OXT</text>'
            f'<text x="{join:.1f}" y="{y}" font-family="DejaVu Sans" font-weight="bold" '
            f'font-size="{size}" fill="{fg}">B</text>'
            f'<text x="{join + b:.1f}" y="{y}" font-family="DejaVu Sans" font-weight="bold" '
            f'font-size="{big}" fill="{ORANGE}">7</text>')


# The splash, at 2x (rendered at 591 x 306): a light card, the logo above
# "OXTB7" and its line, and below SPLASH_ART_BOTTOM (1x) nothing but the
# card, where the IDE writes its loading status.
SPLASH_ART_BOTTOM = 232
SPLASH_STATUS = (0, 255, 591, 280)


def splash():
    return svg(1182, 612, f'''<defs><radialGradient id="desk" gradientUnits="userSpaceOnUse" cx="591" cy="0" r="1000">
<stop offset="0" stop-color="#FFFFFF"/><stop offset="0.75" stop-color="#DCE3EA"/></radialGradient>
<radialGradient id="warm" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{ORANGE}" stop-opacity="0.16"/>
<stop offset="1" stop-color="{ORANGE}" stop-opacity="0"/></radialGradient>
<radialGradient id="drop" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#000" stop-opacity="0.22"/>
<stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient></defs>
<rect width="1182" height="612" fill="url(#desk)"/>
<circle cx="591" cy="136" r="200" fill="url(#warm)"/>
<ellipse cx="591" cy="236" rx="90" ry="18" fill="url(#drop)"/>
{nested_logo(481, 24, 220)}{wordmark(591, 340, 64, anchor='middle')}
<text x="591" y="392" text-anchor="middle" font-family="DejaVu Sans" font-size="23" fill="{GREY}">OpenXTalk Beyond 7: the OpenXTalk 7 engine, kept going</text>
<rect x="391" y="424" width="400" height="3" rx="1.5" fill="{ORANGE}" fill-opacity="0.55"/>''')


def about():
    # 532 x 327, white as before; the logo and the wordmark where OXT Lite 7's
    # logo was (x 18 to 190, y 20 to 100)
    return svg(532, 327, f'''<rect width="532" height="327" fill="#FFFFFF"/>
{nested_logo(14, 16, 84)}{wordmark(104, 76, 38)}''')


def logo_wide():
    # 402 x 108 (logo@extra-high; logo.png is it at half size)
    return svg(402, 108, f'{nested_logo(4, 4, 100)}{wordmark(114, 74, 60)}')


def logo_wide_dark():
    # logo_wide with a light "B", for the Start Center while the IDE is
    # dark (revCore's ideCoreFolderPath gives logo-dark.png then)
    return svg(402, 108, f'{nested_logo(4, 4, 100)}{wordmark(114, 74, 60, fg=INK_ON_DARK)}')


def logo_tall():
    # 248 x 152 (logo-8)
    return svg(248, 152, f'{nested_logo(74, 2, 100)}{wordmark(124, 142, 34, anchor="middle")}')


def document():
    """A page with its corner folded and the logo on it: stack files."""
    return svg(1024, 1024, f'''<defs><linearGradient id="page" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#E4E8EC"/></linearGradient></defs>
<path d="M200 40 H660 L860 240 V984 H200 Z" fill="url(#page)" stroke="#9AA3AD" stroke-width="12" stroke-linejoin="round"/>
<path d="M660 40 V240 H860 Z" fill="#C9D0D7" stroke="#9AA3AD" stroke-width="12" stroke-linejoin="round"/>
{nested_logo(270, 330, 520)}''')


def document_small():
    return svg(1024, 1024, f'''<path d="M170 30 H680 L880 230 V994 H170 Z" fill="#FFFFFF" stroke="#7D8792" stroke-width="40" stroke-linejoin="round"/>
<path d="M680 30 V230 H880 Z" fill="#C9D0D7" stroke="#7D8792" stroke-width="40" stroke-linejoin="round"/>
<svg x="215" y="300" width="620" height="620" viewBox="0 0 1024 1024">{icon_small().split(chr(10), 1)[1]}''')


def resource_center_top():
    """The Resource Center's banner (2000 x 50): its window shows the left
    of it, so the logo and wordmark are at the left, on white, with the
    grey line under it that LiveCode's had (revresourcecenter.rev's
    updateHeaderFooter; its title, resource-center-title.png, is on the
    right)."""
    return svg(2000, 50, f'''<rect width="2000" height="50" fill="#FFFFFF"/>
<g transform="translate(12 5) scale(0.4)">{nested_logo(4, 4, 100)}{wordmark(114, 74, 60)}</g>
<rect y="49" width="2000" height="1" fill="#BEBEBE"/>''')


def resource_center_bottom():
    """The Resource Center's footer (2000 x 50), under its Copy Script and
    other buttons: OXT-Beyond's light slate in place of LiveCode's green."""
    return svg(2000, 50, '''<defs><linearGradient id="foot" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#E2E8F0"/><stop offset="1" stop-color="#CBD5E1"/></linearGradient></defs>
<rect width="2000" height="50" fill="url(#foot)"/><rect width="2000" height="1" fill="#94A3B8"/>''')


DRAWINGS = {
    'document.svg': document,
    'document-small.svg': document_small,
    'icon.svg': icon,
    'icon-small.svg': icon_small,
    'splash.svg': splash,
    'about.svg': about,
    'logo-wide.svg': logo_wide,
    'logo-wide-dark.svg': logo_wide_dark,
    'logo-tall.svg': logo_tall,
    'resource-center-top.svg': resource_center_top,
    'resource-center-bottom.svg': resource_center_bottom,
}


def render(name, out, width, height):
    import cairosvg
    cairosvg.svg2png(url=os.path.join(HERE, 'svg', name), write_to=out,
                     output_width=width, output_height=height)
    print('wrote %s (%d x %d)' % (os.path.relpath(out, REPO), width, height))


def main():
    os.makedirs(os.path.join(HERE, 'svg'), exist_ok=True)
    for name, draw in DRAWINGS.items():
        with open(os.path.join(HERE, 'svg', name), 'w', encoding='utf-8', newline='\n') as f:
            f.write(draw())
    png = os.path.join(HERE, 'png')
    os.makedirs(png, exist_ok=True)
    for n in ICON_SIZES:
        render('icon-small.svg' if n <= SMALL_ICON_MAX else 'icon.svg',
               os.path.join(png, 'oxtb7-%d.png' % n), n, n)
    render('icon.svg', os.path.join(png, 'oxtb7-63x64.png'), 63, 64)
    render('splash.svg', os.path.join(SKIN, 'splash.png'), 591, 306)
    render('about.svg', os.path.join(SKIN, 'about-background.png'), 532, 327)
    render('logo-wide.svg', os.path.join(SKIN, 'logo.png'), 201, 54)
    render('logo-wide.svg', os.path.join(SKIN, 'logo@extra-high.png'), 402, 108)
    render('logo-wide-dark.svg', os.path.join(SKIN, 'logo-dark.png'), 201, 54)
    render('logo-wide-dark.svg', os.path.join(SKIN, 'logo-dark@extra-high.png'), 402, 108)
    render('logo-tall.svg', os.path.join(SKIN, 'logo-8.png'), 248, 152)
    render('resource-center-top.svg', os.path.join(SKIN, 'resource-center-top.png'), 2000, 50)
    render('resource-center-bottom.svg', os.path.join(SKIN, 'resource-center-bottom.png'), 2000, 50)
    for n in ICON_SIZES:
        render('document-small.svg' if n <= SMALL_ICON_MAX else 'document.svg',
               os.path.join(png, 'oxtb7-document-%d.png' % n), n, n)
    import shutil
    shutil.copyfile(os.path.join(png, 'oxtb7-32.png'), os.path.join(RSRC, 'appicon-32.png'))
    print('wrote engine/rsrc/appicon-32.png')

    sys.path.insert(0, HERE)
    import ico
    import icns
    win_sizes = (16, 24, 32, 48, 64, 128, 256)
    mac_sizes = (32, 64, 128, 256, 512, 1024)
    for kind, names in (('', ('development.ico', 'standalone.ico', 'installer.ico')),
                        ('-document', ('document.ico',))):
        for name in names:
            ico.write(os.path.join(RSRC, name), [os.path.join(png, 'oxtb7%s-%d.png' % (kind, n)) for n in win_sizes])
            print('wrote engine/rsrc/%s' % name)
    for kind, names in (('', ('LiveCode.icns', 'Standalone.icns', 'Installer.icns')),
                        ('-document', ('LiveCodeDoc.icns', 'StandaloneDoc.icns'))):
        data = icns.build_from_files([os.path.join(png, 'oxtb7%s-%d.png' % (kind, n)) for n in mac_sizes])
        for name in names:
            with open(os.path.join(RSRC, name), 'wb') as f:
                f.write(data)
            print('wrote engine/rsrc/%s' % name)
    return 0


if __name__ == '__main__':
    sys.exit(main())
