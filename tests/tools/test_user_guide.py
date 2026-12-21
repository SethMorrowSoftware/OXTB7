"""OXTB7's User Guide: what Help > User Guide opens.

The guide is written in ide/Tools/Documentation/guide/user-guide.md and
made into the page beside it by tools/user_guide.py. Before, the menu
item opened Revolution 4.5's guide of 2010 (pdf/the IDE User Guide.pdf),
which stays for the Resource Center's Launch PDF.
tests/ide/help-menu.livecodescript opens it through the Help menu's
library with the engine.
"""
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools'))

import user_guide  # noqa: E402

GUIDE = user_guide.GUIDE
TOOLSET = os.path.join(ROOT, 'ide', 'Tools', 'Toolset')
LIBRARY = os.path.join(TOOLSET, 'libraries', 'oxtbhelp.livecodescript')
MENUBAR = os.path.join(TOOLSET, 'palettes', 'revmenubar.rev')


def text(path):
    with open(path, encoding='utf-8') as f:
        return f.read().replace('\r\n', '\n')


def png(width, height):
    """A PNG of one colour, width by height"""
    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data))
    raw = b''.join(b'\x00' + b'\xff\xff\xff' * width for _ in range(height))
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 2, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))


class Folder:
    """A guide's folder of its own, with the pictures named"""

    def __init__(self, pictures=()):
        self.path = tempfile.mkdtemp()
        os.mkdir(os.path.join(self.path, 'images'))
        for name in pictures:
            with open(os.path.join(self.path, 'images', name), 'wb') as f:
                f.write(png(30, 20))

    def __enter__(self):
        return self.path

    def __exit__(self, *exc):
        shutil.rmtree(self.path)


class TheCommittedGuide(unittest.TestCase):
    def test_the_page_is_what_its_text_makes(self):
        r = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'user_guide.py'), '--check'],
                           capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_it_is_oxtb7s(self):
        page = text(os.path.join(GUIDE, 'index.html'))
        self.assertIn('<title>OXTB7 User Guide</title>', page)
        self.assertIn('<h1>OXTB7 User Guide</h1>', page)
        for word in ('RunRev', 'runrev', 'livecode.com', 'Revolution 4.5', 'Lessons Portal'):
            self.assertNotIn(word, page)

    def test_it_has_its_parts(self):
        page = text(os.path.join(GUIDE, 'index.html'))
        for part in ('Your first stack', 'Stacks, cards and controls', 'Writing scripts',
                     "The IDE's windows", 'Finding what goes wrong', 'Preferences',
                     'Making an application', 'Files and folders', 'Keyboard shortcuts',
                     'Getting help'):
            self.assertIn('>%s</h2>' % part.replace("'", '&#x27;'), page, part)
        # and the list of them at the top
        self.assertIn('<nav class="contents"', page)

    def test_its_pictures_are_small_and_all_shown(self):
        folder = os.path.join(GUIDE, 'images')
        names = sorted(os.listdir(folder))
        self.assertGreaterEqual(len(names), 8)
        total = 0
        for name in names:
            path = os.path.join(folder, name)
            width, height = user_guide.png_size(path, name)
            self.assertLessEqual(width, 1200, name)
            total += os.path.getsize(path)
        # the package carries them: windows of the IDE, not photographs
        self.assertLess(total, 400 * 1024)

    def test_the_shortcuts_it_lists_are_the_menus(self):
        """Each row of the guide's table of keys, and the menu item of the
        IDE's menu bar (revmenubar.rev) that has that key"""
        rows = {
            'Ctrl+O': b'&Open Stack.../O', 'Ctrl+W': b'&Close/W', 'Ctrl+S': b'(&Save/S',
            'Ctrl+P': b'(&Print Card.../P', 'Ctrl+Q': b'&Quit/Q', 'Ctrl+Z': b'&Undo/Z',
            'Ctrl+D': b'(&Duplicate /D', 'Ctrl+A': b'Select All/A',
            'Ctrl+F': b'Find and Replace.../F', 'Ctrl+9': b'!u&Browse Tool/9',
            'Ctrl+0': b'!r&Pointer Tool/0', 'Ctrl+T': b'!c&Tools Palette/T',
            'Ctrl+M': b'&Message Box/M', 'Ctrl+K': b'(&Stack Inspector/K',
            'Ctrl+E': b'(Object Script/E', 'Ctrl+G': b'(&Group Selected/G',
            'Ctrl+R': b'(&Edit Group/R', 'Ctrl+N': b'(&New Card/N',
            'Ctrl+;': b'(!nPlain/;', 'Ctrl+B, Ctrl+I, Ctrl+U': b'(!n&Bold/B',
            'Ctrl+1 to Ctrl+5': b'(Go &First/1',
        }
        with open(MENUBAR, 'rb') as f:
            stack = f.read()
        source = text(os.path.join(GUIDE, 'user-guide.md'))
        table = source[source.index('## Keyboard shortcuts'):source.index('## Getting help')]
        listed = re.findall(r'^\| (Ctrl[^|]*?) \|', table, re.M)
        for keys in listed:
            self.assertIn(keys, rows.keys() | {'Ctrl+X, Ctrl+C, Ctrl+V', 'Ctrl+[ and Ctrl+]'}, keys)
        for keys, item in rows.items():
            self.assertIn(keys, listed)
            self.assertIn(item, stack, keys)

    def test_the_help_menu_opens_it(self):
        library = text(LIBRARY)
        action = library[library.index('function oxtbHelpAction'):library.index('end oxtbHelpAction')]
        self.assertIn('case "User Guide"\n         if there is a file oxtbUserGuideFile() then '
                      'return "document" & tab & oxtbUserGuideFile()\n         return "url" & tab & kUserGuideOnline',
                      action)
        # where Check for Updates brought a Toolset without the guide: the
        # same guide as GitHub shows it, at the path it is written at
        online = re.search(r'constant kUserGuideOnline = "([^"]+)"', library).group(1)
        self.assertEqual(online, 'https://github.com/SethMorrowSoftware/OXTB7/blob/main/'
                         + os.path.relpath(user_guide.SOURCE, ROOT).replace(os.sep, '/'))
        self.assertIn('function oxtbUserGuideFile\n   return revEnvironmentDocumentationPath() & '
                      '"/guide/index.html"\nend oxtbUserGuideFile', library)
        self.assertNotIn('"/pdf/the IDE User Guide.pdf"', action)
        # the Start Center's link says what it opens
        self.assertNotIn('as a PDF', library)
        self.assertIn('"User Guide" & tab & "Your first stack, and every window"', library)


    def test_the_script_editors_help_menu_opens_it_too(self):
        """Its Help > User Guide opened the PDF of 2010
        (revDocumentationLaunchUserGuide); its items but Documentation Pane
        now go to the Help menu's library, as the menu bar's do"""
        with open(os.path.join(TOOLSET, 'palettes', 'revscripteditor.rev'), 'rb') as f:
            stack = f.read()
        start = stack.index(b'private command handleHelpMenuPick pItemName\n')
        pick = stack[start:stack.index(b'end handleHelpMenuPick', start)]
        self.assertIn(b'dispatch "oxtbHelpMenuPick" to stack "oxtbHelp" with pItemName', pick)
        self.assertIn(b'sePaneShow "Documentation"', pick)
        self.assertNotIn(b'revDocumentationLaunchUserGuide', pick)
        # its menu's items are ones the library answers
        library = text(LIBRARY)
        action = library[library.index('function oxtbHelpAction'):library.index('end oxtbHelpAction')]
        for item in ('Dictionary', 'Resource Center', 'Start Center', 'User Guide', 'About OXTB7'):
            self.assertIn(b'\n' + item.encode() + b'\n' if item != 'About OXTB7' else b'\nAbout OXTB7   \n',
                          stack)
            self.assertIn('case "%s"' % item, action)
        # the Resource Center's Launch PDF still opens the PDF of 2010
        with open(os.path.join(TOOLSET, 'palettes', 'revdocumentationlibrary.rev'), 'rb') as f:
            docs = f.read()
        self.assertIn(b'put environmentDocumentationPath() & "/pdf/the IDE User Guide.pdf" into tFile', docs)


class TheMaker(unittest.TestCase):
    def render(self, source, pictures=()):
        with Folder(pictures) as folder:
            return user_guide.render(source, folder)

    def test_headings_get_ids_and_the_contents_list_them(self):
        page = self.render('# Guide\n\nWords.\n\n## First part\n\n### A window\n\n## Second\n')
        self.assertIn('<h1>Guide</h1>', page)
        self.assertIn('<h2 id="first-part">First part</h2>', page)
        self.assertIn('<h3 id="a-window">A window</h3>', page)
        self.assertIn('<li><a href="#first-part">First part</a>\n<ol>\n<li><a href="#a-window">A window</a></li>\n'
                      '</ol></li>\n<li><a href="#second">Second</a>\n</li>', page)
        # before the first part, after the words under the title
        self.assertLess(page.index('<p>Words.</p>'), page.index('<nav'))
        self.assertLess(page.index('<nav'), page.index('<h2 id="first-part"'))

    def test_every_word_is_escaped(self):
        page = self.render('# A <b>title</b>\n\nif x < 3 & y > 2 then "go"\n\n```\nput "<a>" & x\n```\n')
        self.assertIn('<h1>A &lt;b&gt;title&lt;/b&gt;</h1>', page)
        self.assertIn('<title>A &lt;b&gt;title&lt;/b&gt;</title>', page)
        self.assertIn('<p>if x &lt; 3 &amp; y &gt; 2 then &quot;go&quot;</p>', page)
        self.assertIn('<pre><code>put &quot;&lt;a&gt;&quot; &amp; x</code></pre>', page)
        self.assertNotIn('<b>', page)

    def test_words_in_a_line(self):
        page = self.render('# T\n\nA `put x` and **bold `code`** and [a link](https://example.org/a?b=1&c=2).\n')
        self.assertIn('<p>A <code>put x</code> and <strong>bold <code>code</code></strong> and '
                      '<a href="https://example.org/a?b=1&amp;c=2">a link</a>.</p>', page)

    def test_lists_and_a_code_block_inside_an_item(self):
        page = self.render('# T\n\n1. Choose File.\n2. Type:\n\n   ```\n   on mouseUp\n      beep\n   end mouseUp\n'
                           '   ```\n\n   then Apply.\n3. Done.\n\n- one\n  line\n- two\n')
        self.assertIn('<ol>\n<li>Choose File.</li>\n<li><p>Type:</p>\n<pre><code>on mouseUp\n   beep\nend mouseUp'
                      '</code></pre>\n<p>then Apply.</p></li>\n<li>Done.</li>\n</ol>', page)
        self.assertIn('<ul>\n<li>one line</li>\n<li>two</li>\n</ul>', page)

    def test_tables(self):
        page = self.render('# T\n\n| Keys | Does |\n| --- | --- |\n| Ctrl+O | Open `x` |\n')
        self.assertIn('<thead><tr><th>Keys</th><th>Does</th></tr></thead>', page)
        self.assertIn('<tr><td>Ctrl+O</td><td>Open <code>x</code></td></tr>', page)
        with self.assertRaises(user_guide.GuideError):
            self.render('# T\n\n| A | B |\n| --- | --- |\n| one |\n')
        with self.assertRaises(user_guide.GuideError):
            self.render('# T\n\n| A | B |\n| one | two |\n')

    def test_a_picture_has_its_size_and_words(self):
        page = self.render('# T\n\n![The Tools palette](images/tools.png)\n', ['tools.png'])
        self.assertIn('<figure><img src="images/tools.png" alt="The Tools palette" width="30" height="20">'
                      '<figcaption>The Tools palette</figcaption></figure>', page)

    def test_a_missing_or_unshown_picture_is_refused(self):
        with self.assertRaisesRegex(user_guide.GuideError, 'not in the guide'):
            self.render('# T\n\n![Gone](images/gone.png)\n')
        with self.assertRaisesRegex(user_guide.GuideError, 'does not show: spare.png'):
            self.render('# T\n\n![Tools](images/tools.png)\n', ['tools.png', 'spare.png'])
        with Folder() as folder:
            with open(os.path.join(folder, 'images', 'photo.png'), 'wb') as f:
                f.write(b'GIF89a not a png at all')
            with self.assertRaisesRegex(user_guide.GuideError, 'not a PNG'):
                user_guide.render('# T\n\n![Photo](images/photo.png)\n', folder)

    def test_links_that_lead_nowhere_are_refused(self):
        with self.assertRaisesRegex(user_guide.GuideError, 'part the guide does not have'):
            self.render('# T\n\nSee [there](#nowhere).\n')
        with self.assertRaisesRegex(user_guide.GuideError, 'not https'):
            self.render('# T\n\nSee [the site](http://example.org).\n')
        with self.assertRaisesRegex(user_guide.GuideError, 'not there'):
            self.render('# T\n\nSee [the PDF](../pdf/gone.pdf).\n')
        with self.assertRaisesRegex(user_guide.GuideError, 'not https'):
            self.render('# T\n\nSee [this](javascript:alert(1)).\n')
        # a part that is there, and a file that is
        self.render('# T\n\nSee [the part](#a-part) and [the picture](images/x.png).\n\n## A part\n'
                    '\n![X](images/x.png)\n', ['x.png'])

    def test_the_guide_must_be_whole(self):
        with self.assertRaisesRegex(user_guide.GuideError, 'never ends'):
            self.render('# T\n\n```\nput 1\n')
        with self.assertRaisesRegex(user_guide.GuideError, 'begin with a # heading'):
            self.render('Words, no title.\n')
        with self.assertRaisesRegex(user_guide.GuideError, 'two headings'):
            self.render('# T\n\n## Part\n\n## Part\n')

    def test_windows_line_ends_make_the_same_page(self):
        source = '# T\n\nWords\nmore.\n\n- one\n- two\n'
        self.assertEqual(self.render(source), self.render(source.replace('\n', '\r\n')))


if __name__ == '__main__':
    unittest.main()
