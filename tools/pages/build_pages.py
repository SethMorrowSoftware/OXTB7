#!/usr/bin/env python3
"""Build OXTB7's GitHub Pages site: one front page with the downloads.

    gh api 'repos/<owner>/oxtb7/releases?per_page=30' > releases.json
    python3 tools/pages/build_pages.py releases.json <out-folder>

The input is the list of the repository's releases as GitHub's REST API
gives it. The page offers the newest stable release, and the newest
pre-release while there is one newer than it, so that people can choose.
Only releases whose tag is v and a digit count: the prebuilts-* releases
(tools/prebuilts.py) hold libraries for the build, not OXTB7. Drafts never
count.

It writes:

    index.html      the front page
    downloads.json  what the page offers, in a fixed form; the Web pages
                    workflow (.github/workflows/pages.yml) compares it
                    with the live site's to decide whether to deploy
    oxtb7.png       the icon, from tools/branding/png

Every word that comes from a release (its name, a file's name) is escaped,
and every link points at this repository's own release files on GitHub,
or the page is not written. OXTB7 runs on the LiveCode 7 engine, which has
no web build, so the site has no web IDE or Stack Player.

Python standard library only.
"""
import html
import json
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ICON = os.path.join(ROOT, 'tools', 'branding', 'png', 'oxtb7-128.png')
REPOSITORY = 'https://github.com/SethMorrowSoftware/OXTB7'

# (the file's name without OXTB7- and its extension, what the page calls
# it, the group it goes in); the order is the page's
PLATFORMS = [
    ('windows-x64', 'Windows, 64-bit', 'Windows'),
    ('windows-x86', 'Windows, 32-bit', 'Windows'),
    ('mac', 'macOS', 'Mac'),
    ('linux-x86_64', 'Linux, 64-bit (x86_64)', 'Linux'),
    ('linux-x86', 'Linux, 32-bit (x86)', 'Linux'),
    ('linux-arm64', 'Linux on ARM, 64-bit (arm64)', 'Linux'),
    ('linux-arm', 'Linux on ARM, 32-bit (armhf)', 'Linux'),
    ('linux-armv6', 'Raspberry Pi 1 and Zero, 32-bit (ARMv6)', 'Linux'),
    ('freebsd-x86_64', 'FreeBSD, 64-bit', 'Other systems'),
    ('haiku-x86_64', 'Haiku, 64-bit', 'Other systems'),
    ('runtimes', 'Standalone runtimes (to build apps for other platforms)', 'Other files'),
]
GROUPS = ['Windows', 'Mac', 'Linux', 'Other systems', 'Other files']
SUMS = 'SHA256SUMS.txt'
# release files that are not for people: the build's own number
HIDDEN = {'buildversion'}
TAG = re.compile(r'^v\d')
ASSET = re.compile(r'^OXTB7-(.+?)\.(zip|tar\.gz|tar\.xz|dmg|exe|msi)$')


class SiteError(Exception):
    pass


def version_key(tag):
    """v7.4.3 -> (7, 4, 3); a pre-release's suffix (v7.5.0-rc.1) sorts it
    below the release of the same numbers"""
    m = re.match(r'^v(\d+(?:\.\d+)*)(.*)$', tag)
    if not m:
        return ((), 0, tag)
    nums = tuple(int(x) for x in m.group(1).split('.'))
    nums += (0,) * (4 - len(nums))
    # the suffix's parts compared one by one, a number as a number
    # (rc.10 after rc.9), as semantic versioning compares them
    suffix = tuple((0, int(x), '') if x.isdigit() else (1, 0, x)
                   for x in re.split(r'[.-]', m.group(2).lstrip('-')) if x)
    return (nums, 0 if m.group(2) else 1, suffix)


def pick(releases):
    """(stable, preview): the newest stable release and, when it is newer
    than that, the newest pre-release; either may be None"""
    ours = [r for r in releases if not r.get('draft') and TAG.match(r.get('tag_name') or '')]
    stable = [r for r in ours if not r.get('prerelease')]
    pre = [r for r in ours if r.get('prerelease')]
    best = max(stable, key=lambda r: version_key(r['tag_name'])) if stable else None
    newest_pre = max(pre, key=lambda r: version_key(r['tag_name'])) if pre else None
    if newest_pre and best and version_key(newest_pre['tag_name']) <= version_key(best['tag_name']):
        newest_pre = None
    return best, newest_pre


def files(release):
    """[(group, label, name, url, size)] in the page's order, then any file
    the table does not know under Other files; SHA256SUMS last"""
    prefix = '%s/releases/download/' % REPOSITORY
    known = {key: (label, group) for key, label, group in PLATFORMS}
    order = {key: i for i, (key, _, _) in enumerate(PLATFORMS)}
    rows, sums = [], None
    for a in release.get('assets') or []:
        name, url = a.get('name') or '', a.get('browser_download_url') or ''
        if name in HIDDEN:
            continue
        # (GitHub's names are not case-sensitive, and its links spell the
        # repository as it is named: OXTB7)
        if not url.lower().startswith(prefix.lower()) or '"' in url or '<' in url:
            raise SiteError('%s: a link that is not one of this repository\'s release files: %r' % (name, url))
        size = int(a.get('size') or 0)
        if name == SUMS:
            sums = ('Other files', 'SHA-256 checksums of every file', name, url, size)
            continue
        m = ASSET.match(name)
        key = m.group(1) if m else None
        if key in known:
            label, group = known[key]
            rows.append((order[key], group, label, name, url, size))
        else:
            rows.append((len(PLATFORMS), 'Other files', name, name, url, size))
    rows.sort(key=lambda r: (r[0], r[3]))
    out = [r[1:] for r in rows]
    if sums:
        out.append(sums)
    return out


def human_size(n):
    if n >= 1024 * 1024:
        return '%d MB' % round(n / (1024 * 1024))
    if n >= 1024:
        return '%d KB' % round(n / 1024)
    return '%d bytes' % n


def downloads(stable, preview):
    """What the page offers, as downloads.json holds it"""
    out = {}
    for key, r in (('stable', stable), ('preview', preview)):
        if r:
            out[key] = {'tag': r['tag_name'], 'name': r.get('name') or r['tag_name'],
                        'files': [[name, url] for _, _, name, url, _ in files(r)]}
    return out


def esc(text):
    return html.escape(str(text), quote=True)


def block(kind, title, words, release):
    date = (release.get('published_at') or '')[:10]
    parts = ['<section class="release %s">' % kind,
             '<h2>%s: %s</h2>' % (esc(title), esc(release.get('name') or release['tag_name'])),
             '<p class="words">%s%s <a href="%s">Release notes</a></p>'
             % (esc(words), (' Published %s.' % esc(date)) if date else '',
                esc('%s/releases/tag/%s' % (REPOSITORY, release['tag_name'])))]
    group = None
    for g, label, name, url, size in files(release):
        if g != group:
            if group is not None:
                parts.append('</ul>')
            parts.append('<h3>%s</h3><ul>' % esc(g))
            group = g
        parts.append('<li><a href="%s">%s</a> <span class="file">%s, %s</span></li>'
                     % (esc(url), esc(label), esc(name), esc(human_size(size))))
    if group is not None:
        parts.append('</ul>')
    parts.append('</section>')
    return '\n'.join(parts)


PAGE = '''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>OXTB7: free, open source xTalk on the LiveCode 7 engine</title>
<link rel="icon" href="oxtb7.png">
<style>
  :root { color-scheme: light dark; --fg: #1f2328; --bg: #ffffff; --muted: #59636e; --line: #d1d9e0; --accent: #0969da; --card: #f6f8fa; }
  @media (prefers-color-scheme: dark) { :root { --fg: #e6edf3; --bg: #0d1117; --muted: #9198a1; --line: #3d444d; --accent: #4493f8; --card: #151b23; } }
  body { margin: 0; font: 16px/1.5 system-ui, -apple-system, "Segoe UI", sans-serif; color: var(--fg); background: var(--bg); }
  main { max-width: 52rem; margin: 0 auto; padding: 2rem 1.25rem 4rem; }
  header { display: flex; gap: 1rem; align-items: center; }
  header img { width: 64px; height: 64px; }
  h1 { margin: 0; font-size: 2rem; }
  .tagline { margin: .25rem 0 0; color: var(--muted); }
  a { color: var(--accent); }
  pre { background: var(--card); border: 1px solid var(--line); border-radius: 6px; padding: .75rem 1rem; overflow-x: auto; }
  .release { border: 1px solid var(--line); border-radius: 8px; padding: .5rem 1.25rem 1rem; margin: 1.5rem 0; background: var(--card); }
  .release.preview { border-style: dashed; }
  .release h2 { margin: .75rem 0 .25rem; font-size: 1.3rem; }
  .release h3 { margin: 1rem 0 .25rem; font-size: 1rem; }
  .release ul { margin: 0; padding-left: 1.25rem; }
  .words, .file { color: var(--muted); }
  .file { font-size: .9em; }
  footer { margin-top: 3rem; color: var(--muted); font-size: .9em; }
</style>
</head>
<body>
<main>
<header>
<img src="oxtb7.png" alt="">
<div>
<h1>OXTB7</h1>
<p class="tagline">A free, open source xTalk development environment on the LiveCode Community 7 engine.</p>
</div>
</header>

<p>You build programs with an English-like scripting language in the
HyperCard tradition: lay out stacks of cards with buttons, fields and
other controls, and write scripts that answer what the user does.</p>

<pre>on mouseUp
   put "Hello, world!" into field "Greeting"
end mouseUp</pre>

<p>OXTB7 stays on the 7 engine on purpose: a fast, well-tested classic
xTalk engine and IDE that keeps running the stacks people already have.
For widgets, LiveCode Builder and the web, see
<a href="https://github.com/SethMorrowSoftware/OpenXTalk-Beyond">OXT-Beyond</a>.</p>

<h2 id="downloads">Downloads</h2>
%(downloads)s

<footer>
<p><a href="%(repo)s/blob/main/ide/Tools/Documentation/guide/user-guide.md">User Guide</a> &middot;
<a href="%(repo)s">Source code</a> &middot;
<a href="%(repo)s/releases">Every release</a> &middot;
<a href="https://openxtalk.org/forum/">OpenXTalk forums</a></p>
<p>OXTB7 is free software under the GNU General Public License v3. It is a
community project built on LiveCode Community 7.1.4 and OXT Lite 7.</p>
</footer>
</main>
</body>
</html>
'''


def build(releases, out):
    stable, preview = pick(releases)
    blocks = []
    if stable:
        blocks.append(block('stable', 'Current release', 'The version to use.', stable))
    if preview:
        blocks.append(block('preview', 'Preview', 'A test build of the next version, for trying new fixes early.', preview))
    if not blocks:
        blocks.append('<p>There is no release yet. <a href="%s/releases">The releases page</a> will have one.</p>'
                      % esc(REPOSITORY))
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, 'index.html'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(PAGE % {'downloads': '\n'.join(blocks), 'repo': esc(REPOSITORY)})
    with open(os.path.join(out, 'downloads.json'), 'w', encoding='utf-8', newline='\n') as f:
        json.dump(downloads(stable, preview), f, indent=1, sort_keys=True)
        f.write('\n')
    shutil.copyfile(ICON, os.path.join(out, 'oxtb7.png'))
    return stable, preview


def main(argv):
    if len(argv) != 3:
        sys.stderr.write(__doc__)
        return 2
    with open(argv[1], encoding='utf-8') as f:
        releases = json.load(f)
    if not isinstance(releases, list):
        sys.stderr.write('%s: not a list of releases\n' % argv[1])
        return 1
    try:
        stable, preview = build(releases, argv[2])
    except SiteError as e:
        sys.stderr.write('%s\n' % e)
        return 1
    for what, r in (('stable', stable), ('preview', preview)):
        print('%s: %s' % (what, r['tag_name'] if r else 'none'))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
