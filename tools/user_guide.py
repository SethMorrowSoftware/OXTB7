#!/usr/bin/env python3
"""Make the User Guide that Help > User Guide opens.

    python3 tools/user_guide.py            write index.html
    python3 tools/user_guide.py --check    fail if index.html is not what
                                           user-guide.md makes

The guide is written in ide/Tools/Documentation/guide/user-guide.md and
read as ide/Tools/Documentation/guide/index.html, in the system's web
browser (oxtbHelpAction's "User Guide" in
ide/Tools/Toolset/libraries/oxtbhelp.livecodescript). Edit the .md, run
this, and commit both. Its pictures are in guide/images/: windows of the
IDE, light, from the screenshot tour (tools/ci/ui_tour.py), whose sample
stack is named as a user's first stack would be.

Before, the menu item opened Revolution 4.5's guide of 2010 (pdf/the IDE
User Guide.pdf), which named a company and an edition that are not
OXTB7's and windows that have changed. That PDF stays, for its chapters
on the language, and the guide links to it.

It reads the little Markdown the guide uses: # headings, paragraphs,
"- " and "1. " lists (an item's further lines indented to its text),
``` code blocks, | tables |, a picture alone on a line (![words](path))
and, in a line, `code`, **bold** and [links](url). Everything else is
text, and every word is escaped. The page is refused (GuideError) when a
picture is missing or not a PNG, a picture in images/ is not used, a link
inside the guide leads nowhere, or a link out of it is not https.

Python standard library only.
"""
import html
import os
import re
import struct
import sys
import urllib.parse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GUIDE = os.path.join(ROOT, 'ide', 'Tools', 'Documentation', 'guide')
SOURCE = os.path.join(GUIDE, 'user-guide.md')
PAGE = os.path.join(GUIDE, 'index.html')
IMAGES = 'images'


class GuideError(Exception):
    pass


def esc(text):
    return html.escape(text, quote=True)


def slug(text):
    return re.sub(r'[^a-z0-9]+', '-', text.lower()).strip('-')


INLINE = re.compile(r'`([^`]+)`|\*\*(.+?)\*\*|\[([^\]]+)\]\(([^)\s]+)\)')


class Page:
    """One rendering: the links and pictures it met, to be checked"""

    def __init__(self, folder):
        self.folder = folder
        self.links = []
        self.pictures = []
        self.headings = []

    def inline(self, text):
        out = []
        last = 0
        for m in INLINE.finditer(text):
            out.append(esc(text[last:m.start()]))
            if m.group(1) is not None:
                out.append('<code>%s</code>' % esc(m.group(1)))
            elif m.group(2) is not None:
                out.append('<strong>%s</strong>' % self.inline(m.group(2)))
            else:
                self.links.append(m.group(4))
                out.append('<a href="%s">%s</a>' % (esc(m.group(4)), self.inline(m.group(3))))
            last = m.end()
        out.append(esc(text[last:]))
        return ''.join(out)

    def picture(self, words, path):
        self.pictures.append(path)
        width, height = png_size(os.path.join(self.folder, *path.split('/')), path)
        return ('<figure><img src="%s" alt="%s" width="%d" height="%d">'
                '<figcaption>%s</figcaption></figure>'
                % (esc(path), esc(words), width, height, esc(words)))


def png_size(path, name):
    try:
        with open(path, 'rb') as f:
            head = f.read(24)
    except OSError:
        raise GuideError('the picture %s is not in the guide\'s folder' % name)
    if head[:8] != b'\x89PNG\r\n\x1a\n' or head[12:16] != b'IHDR':
        raise GuideError('the picture %s is not a PNG' % name)
    return struct.unpack('>II', head[16:24])


PICTURE = re.compile(r'^!\[([^\]]+)\]\(([^)\s]+)\)$')
ORDERED = re.compile(r'^(\d+)\. ')


def blocks(lines, page):
    """The HTML of lines of the guide, block by block"""
    out = []
    i = 0
    while i < len(lines):
        line = lines[i]
        if not line.strip():
            i += 1
        elif line.startswith('```'):
            j = i + 1
            while j < len(lines) and not lines[j].startswith('```'):
                j += 1
            if j == len(lines):
                raise GuideError('a code block that never ends: %r' % line)
            out.append('<pre><code>%s</code></pre>' % esc('\n'.join(lines[i + 1:j])))
            i = j + 1
        elif line.startswith('#'):
            level = len(line) - len(line.lstrip('#'))
            text = line[level:].strip()
            if level > 3 or not text:
                raise GuideError('a heading the guide does not use: %r' % line)
            ident = slug(text)
            if any(h[1] == ident for h in page.headings):
                raise GuideError('two headings are both %r' % text)
            page.headings.append((level, ident, text))
            if level == 1:
                out.append('<h1>%s</h1>' % page.inline(text))
            else:
                out.append('<h%d id="%s">%s</h%d>' % (level, ident, page.inline(text), level))
            i += 1
        elif PICTURE.match(line):
            m = PICTURE.match(line)
            out.append(page.picture(m.group(1), m.group(2)))
            i += 1
        elif line.startswith('|'):
            j = i
            while j < len(lines) and lines[j].startswith('|'):
                j += 1
            out.append(table(lines[i:j], page))
            i = j
        elif line.startswith('- ') or ORDERED.match(line):
            ordered = bool(ORDERED.match(line))
            items = []
            while i < len(lines):
                line = lines[i]
                marker = ORDERED.match(line) if ordered else (line.startswith('- ') or None)
                if not marker:
                    break
                indent = marker.end() if ordered else 2
                body = [line[indent:]]
                i += 1
                while i < len(lines):
                    if lines[i].startswith(' ' * indent):
                        body.append(lines[i][indent:])
                    elif not lines[i].strip() and i + 1 < len(lines) and lines[i + 1].startswith(' ' * indent):
                        body.append('')
                    else:
                        break
                    i += 1
                items.append(body)
                # a blank line between items keeps the list going
                if i + 1 < len(lines) and not lines[i].strip() and (
                        (ORDERED.match(lines[i + 1]) if ordered else lines[i + 1].startswith('- '))):
                    i += 1
            tag = 'ol' if ordered else 'ul'
            parts = []
            for body in items:
                if '' in body or any(b.startswith(('```', '|', '- ', '![')) for b in body):
                    parts.append('<li>%s</li>' % '\n'.join(blocks(body, page)))
                else:
                    parts.append('<li>%s</li>' % page.inline(' '.join(b.strip() for b in body)))
            out.append('<%s>\n%s\n</%s>' % (tag, '\n'.join(parts), tag))
        else:
            j = i
            while j < len(lines) and lines[j].strip() and not lines[j].startswith(('```', '#', '|', '- ')) \
                    and not ORDERED.match(lines[j]) and not PICTURE.match(lines[j]):
                j += 1
            out.append('<p>%s</p>' % page.inline(' '.join(l.strip() for l in lines[i:j])))
            i = j
    return out


def cells(line):
    line = line.strip()
    if not line.endswith('|'):
        raise GuideError('a table line that does not end with |: %r' % line)
    return [c.strip() for c in line.strip('|').split('|')]


def table(lines, page):
    if len(lines) < 3 or not re.match(r'^\|( *-+ *\|)+$', lines[1].strip()):
        raise GuideError('a table needs a heading line, a line of dashes and rows: %r' % lines[0])
    head = cells(lines[0])
    rows = [cells(l) for l in lines[2:]]
    for row in rows:
        if len(row) != len(head):
            raise GuideError('a table row with %d cells, not %d: %r' % (len(row), len(head), row))
    parts = ['<table>', '<thead><tr>%s</tr></thead>' % ''.join('<th>%s</th>' % page.inline(c) for c in head),
             '<tbody>']
    for row in rows:
        parts.append('<tr>%s</tr>' % ''.join('<td>%s</td>' % page.inline(c) for c in row))
    parts += ['</tbody>', '</table>']
    return '\n'.join(parts)


def contents(headings):
    """The list of the guide's parts, for the top of the page"""
    out = ['<nav class="contents" aria-label="Contents">', '<h2 class="contents-title">Contents</h2>', '<ol>']
    open_sub = False
    for level, ident, text in headings:
        if level == 2:
            if open_sub:
                out.append('</ol></li>')
                open_sub = False
            elif len(out) > 3:
                out.append('</li>')
            out.append('<li><a href="#%s">%s</a>' % (ident, esc(text)))
        elif level == 3:
            if not open_sub:
                out.append('<ol>')
                open_sub = True
            out.append('<li><a href="#%s">%s</a></li>' % (ident, esc(text)))
    if open_sub:
        out.append('</ol></li>')
    elif len(out) > 3:
        out.append('</li>')
    out += ['</ol>', '</nav>']
    return '\n'.join(out)


TEMPLATE = '''<!DOCTYPE html>
<html lang="en">
<!-- Made from user-guide.md by tools/user_guide.py: edit that, not this. -->
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>%(title)s</title>
<style>
  :root { color-scheme: light dark; --fg: #1f2328; --bg: #ffffff; --muted: #59636e; --line: #d1d9e0; --accent: #0969da; --card: #f6f8fa; }
  @media (prefers-color-scheme: dark) { :root { --fg: #e6edf3; --bg: #0d1117; --muted: #9198a1; --line: #3d444d; --accent: #4493f8; --card: #151b23; } }
  body { margin: 0; font: 16px/1.55 system-ui, -apple-system, "Segoe UI", sans-serif; color: var(--fg); background: var(--bg); }
  main { max-width: 52rem; margin: 0 auto; padding: 2rem 1.25rem 4rem; }
  h1 { font-size: 2rem; margin: 0 0 1rem; }
  h2 { font-size: 1.45rem; margin: 2.5rem 0 .5rem; padding-bottom: .3rem; border-bottom: 1px solid var(--line); }
  h3 { font-size: 1.15rem; margin: 1.75rem 0 .4rem; }
  a { color: var(--accent); }
  code { font: .9em ui-monospace, "Cascadia Mono", Menlo, Consolas, monospace; background: var(--card); border: 1px solid var(--line); border-radius: 4px; padding: 0 .25em; }
  pre { background: var(--card); border: 1px solid var(--line); border-radius: 6px; padding: .75rem 1rem; overflow-x: auto; }
  :not(pre) > code { white-space: nowrap; }
  pre code { background: none; border: 0; padding: 0; }
  li { margin: .2rem 0; }
  table { border-collapse: collapse; margin: 1rem 0; width: 100%%; }
  th, td { border: 1px solid var(--line); padding: .35rem .6rem; text-align: left; vertical-align: top; }
  th { background: var(--card); }
  figure { margin: 1.25rem 0; }
  figure img { display: block; max-width: 100%%; height: auto; border: 1px solid var(--line); border-radius: 4px; }
  figcaption { color: var(--muted); font-size: .9em; margin-top: .35rem; }
  .contents { border: 1px solid var(--line); border-radius: 8px; background: var(--card); padding: .25rem 1.25rem .75rem; margin: 1.5rem 0 2rem; }
  .contents-title { border: 0; font-size: 1.05rem; margin: .75rem 0 .25rem; }
  .contents ol { margin: 0; padding-left: 1.25rem; }
</style>
</head>
<body>
<main>
%(body)s
</main>
</body>
</html>
'''


def render(text, folder=GUIDE):
    """The page that text makes, after checking its links and pictures"""
    page = Page(folder)
    lines = text.replace('\r\n', '\n').split('\n')
    body = blocks(lines, page)
    if not page.headings or page.headings[0][0] != 1:
        raise GuideError('the guide must begin with a # heading, its title')
    title = page.headings[0][2]
    # the contents go before the first part
    first = next((n for n, b in enumerate(body) if b.startswith('<h2')), len(body))
    body.insert(first, contents(page.headings[1:]))
    check(page)
    return TEMPLATE % {'title': esc(title), 'body': '\n'.join(body)}


def check(page):
    anchors = {h[1] for h in page.headings}
    for link in page.links:
        if link.startswith('#'):
            if link[1:] not in anchors:
                raise GuideError('a link to a part the guide does not have: %s' % link)
        elif re.match(r'^[a-z]+:', link):
            if not link.startswith('https://'):
                raise GuideError('a link out of the guide that is not https: %s' % link)
        else:
            target = os.path.normpath(os.path.join(page.folder, urllib.parse.unquote(link.split('#')[0])))
            if not os.path.exists(target):
                raise GuideError('a link to a file that is not there: %s' % link)
    used = set()
    for path in page.pictures:
        if not path.startswith(IMAGES + '/') or '..' in path:
            raise GuideError('a picture outside images/: %s' % path)
        used.add(path[len(IMAGES) + 1:])
    folder = os.path.join(page.folder, IMAGES)
    there = set(os.listdir(folder)) if os.path.isdir(folder) else set()
    unused = sorted(there - used)
    if unused:
        raise GuideError('pictures in images/ the guide does not show: %s' % ', '.join(unused))


def main(argv):
    if argv[1:] not in ([], ['--check']):
        sys.stderr.write(__doc__)
        return 2
    with open(SOURCE, encoding='utf-8') as f:
        source = f.read()
    try:
        made = render(source)
    except GuideError as e:
        sys.stderr.write('user-guide.md: %s\n' % e)
        return 1
    if argv[1:] == ['--check']:
        try:
            with open(PAGE, encoding='utf-8') as f:
                have = f.read().replace('\r\n', '\n')
        except OSError:
            have = None
        if have != made:
            sys.stderr.write('%s is not what user-guide.md makes: run python3 tools/user_guide.py\n'
                             % os.path.relpath(PAGE, ROOT))
            return 1
        print('the User Guide is up to date')
        return 0
    with open(PAGE, 'w', encoding='utf-8', newline='\n') as f:
        f.write(made)
    print('wrote %s' % os.path.relpath(PAGE, ROOT))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
