"""ide/Tools/Open Source Licenses.txt: the licences of the third-party code in
OXTB7, which every download carries (at its top, and in Runtime/Licenses of
OXTB7-runtimes.zip). Most of those licences ask that their notice goes with
every binary copy, so the file must hold the text of each library that is
compiled in: a new library, or a new version whose licence reads differently,
fails here until its text is in the file.

    python3 -m unittest discover -s tests/tools"""

import os
import re
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FILE = 'ide/Tools/Open Source Licenses.txt'
SEPARATOR = '-' * 73
LGPL = 'GNU Lesser General Public License, version 2.1'

# What a source file says that is under the GPL, or the Library GPL, version 2
# and no later one
VERSION_2_ALONE = re.compile(r'GNU (Library )?General Public License as published by the Free Software Foundation[;,] '
                             r'(either )?version 2 of the License(?!,? or)')

# The licence files of the source tree, and the part of the file that has
# their words. (start, end): only that much of the file is a licence.
TEXTS = [
    ('prebuilt/licenses/OpenSSL-3.txt', 'OpenSSL'),
    ('prebuilt/licenses/curl.txt', 'curl'),
    ('prebuilt/licenses/ICU-58.txt', 'ICU'),
    ('thirdparty/libcairo/docs/COPYING-LGPL-2.1', LGPL),
    ('thirdparty/libcef/LICENSE.txt', 'Chromium Embedded Framework (CEF)'),
    ('thirdparty/libfreetype/docs/FTL.TXT', 'FreeType'),
    ('thirdparty/libgif/docs/COPYING', 'giflib', 'Permission is hereby granted', None),
    ('thirdparty/libiodbc/docs/LICENSE.BSD', 'iODBC'),
    ('thirdparty/libjpeg/docs/README', 'jpeglib', 'LEGAL ISSUES\n============', 'assumed by the product vendor.'),
    # (the same licence as cairo's, but for the FSF's address)
    ('thirdparty/libmysql/COPYING.LIB', LGPL, 'Preamble\n', 'END OF TERMS AND CONDITIONS'),
    ('thirdparty/libpcre/docs/LICENCE', 'PCRE'),
    ('thirdparty/libpng/docs/LICENSE', 'libpng'),
    ('thirdparty/libpq/docs/COPYRIGHT', 'PostgreSQL'),
    ('thirdparty/libsqlite/docs/LICENSE', 'sqlitedataset', 'Permission is hereby granted', None),
    ('thirdparty/libxml/docs/COPYING', 'libxml2'),
    ('thirdparty/libxslt/docs/COPYING', 'libxslt'),
    ('thirdparty/libz/docs/README', 'zLib', '(C) 1995-', 'madler@alumni.caltech.edu'),
    ('thirdparty/libzip/docs/LICENSE', 'libzip'),
]

# The folders of thirdparty/, and the part that has the licence of what is
# compiled from each. None: nothing of it is in a download.
FOLDERS = {
    'haiku-runtime': 'GTK, Pango, gdk-pixbuf and ATK',
    'headers': None,            # X11's and GTK's, for the build
    'libcairo': 'cairo',
    'libcef': 'Chromium Embedded Framework (CEF)',
    'libcurl': 'curl',
    'libexpat': None,           # Android's Skia only, which no download has
    'libfreetype': 'FreeType',
    'libgif': 'giflib',
    'libharfbuzz': None,        # Android's text only
    'libiodbc': 'iODBC',
    'libjpeg': 'jpeglib',
    'libmysql': 'MariaDB Connector/C',
    'libopenssl': 'OpenSSL',
    'libpcre': 'PCRE',
    'libpng': 'libpng',
    'libpq': 'PostgreSQL',
    'libskia': 'skia',
    'libsqlite': 'sqlitedataset',
    'libxml': 'libxml2',
    'libxslt': 'libxslt',
    'libz': 'zLib',
    'libzip': 'libzip',
    'tools': None,              # used by the build
}


def read(rel):
    with open(os.path.join(ROOT, *rel.split('/')), 'rb') as f:
        data = f.read()
    try:
        text = data.decode('utf-8')
    except UnicodeDecodeError:
        text = data.decode('latin-1')
    return text.replace('\r\n', '\n').replace('\r', '\n')


def words(text):
    """The words of a licence, whatever its line breaks and comment marks
    (the file is plain ASCII: the About box shows it as the platform's own
    text)."""
    text = text.replace('\u00a9', '(c)')
    return ' '.join(w for w in text.split() if not re.match(r'(//+|/?\*+/?|#+)$', w))


def parts():
    """The text above the first line of dashes, and [(heading, body)]"""
    chunks = read(FILE).split('\n\n' + SEPARATOR + '\n\n')
    return chunks[0], [tuple(c.split('\n', 1)) for c in chunks[1:]]


def part(name):
    """The words of the one part whose heading starts with name"""
    found = [body for heading, body in parts()[1] if heading.startswith(name)]
    if len(found) != 1:
        raise AssertionError('%d parts of %s start with %r' % (len(found), FILE, name))
    return words(found[0])


class TheFile(unittest.TestCase):

    def test_the_list_at_the_top_is_the_parts(self):
        intro, found = parts()
        listed = [line[2:] for line in intro.split('\n') if line.startswith('  ')]
        self.assertGreater(len(listed), 20)
        self.assertEqual(listed, [heading for heading, _ in found])
        self.assertEqual(len(listed), len(set(listed)))

    def test_it_says_where_oxtb7s_own_licence_and_source_are(self):
        intro = ' '.join(parts()[0].split())
        self.assertIn('OXTB7 itself is under the GNU General Public License, version 3: see "License Agreement.txt"',
                      intro)
        self.assertIn('is at the tag of each release in https://github.com/SethMorrowSoftware/OXTB7.', intro)
        self.assertTrue(os.path.isfile(os.path.join(ROOT, 'ide', 'Tools', 'License Agreement.txt')))

    def test_the_about_box_can_show_every_character(self):
        # It reads the file as the platform's own text, so only ASCII looks
        # the same everywhere. (LiveCode's file had a broken copyright sign,
        # and zlib's licence with "<''copyright holders''>" for its authors.)
        with open(os.path.join(ROOT, *FILE.split('/')), 'rb') as f:
            data = f.read()
        self.assertEqual(sorted(set(data) - set(range(32, 127)) - {9, 10}), [])
        self.assertNotIn(b"<''", data)

    def test_it_points_the_right_way(self):
        # "given in full above"
        found = parts()[1]
        headings = [h for h, _ in found]
        count = 0
        for i, (heading, body) in enumerate(found):
            for m in re.finditer(r'(GNU [\w ]+ License, version 2(?:\.1)?),? (?:is |\()?given in full (above|below)',
                                 words(body)):
                self.assertIn(m.group(1), headings, heading)
                self.assertEqual(m.group(2), 'above' if headings.index(m.group(1)) < i else 'below', heading)
                count += 1
        self.assertEqual(count, len(re.findall(r'given in\s+full', read(FILE))))
        self.assertGreater(count, 2)


class TheTexts(unittest.TestCase):

    def test_the_licence_files_of_the_tree_are_in_it(self):
        for rel, name, *cut in TEXTS:
            with self.subTest(rel):
                text = read(rel)
                if cut:
                    start = text.index(cut[0])
                    end = len(text) if cut[1] is None else text.index(cut[1], start) + len(cut[1])
                    text = text[start:end]
                self.assertIn(words(text), part(name))

    def test_every_third_party_folder_has_a_part(self):
        folder = os.path.join(ROOT, 'thirdparty')
        found = {n for n in os.listdir(folder) if os.path.isdir(os.path.join(folder, n))}
        # (a build leaves its own folders there too: only the known ones that
        # are gone, and new ones with sources, are news)
        new = {n for n in found - set(FOLDERS)
               if any(f.endswith(('.c', '.cc', '.cpp', '.gyp', '.h')) for _, _, files in
                      os.walk(os.path.join(folder, n)) for f in files) and n != 'BSD'}
        self.assertEqual(new, set(), 'add the licence text of these to %s, and the part to this list' % FILE)
        self.assertEqual(set(FOLDERS) - found, set())
        for name in FOLDERS.values():
            if name:
                self.assertTrue(part(name))

    def test_the_versions_are_the_ones_built(self):
        headings = [h for h, _ in parts()[1]]
        pins = dict(re.findall(r'(?m)^(\w+) (\S+) https://', read('prebuilt/versions/sources')))
        cairo = dict(re.findall(r'(?m)^#define CAIRO_VERSION_(\w+) (\d+)', read('thirdparty/libcairo/cairo-version.h')))
        pixman = dict(re.findall(r'(?m)^#define PIXMAN_VERSION_(\w+)\s+(\d+)',
                                 read('thirdparty/libcairo/src/pixman-version.h')))
        mariadb, = re.findall(r'(?m)^#define MARIADB_PACKAGE_VERSION "([\d.]+)"',
                              read('thirdparty/libmysql/include/mariadb_version.h'))
        for heading in ('OpenSSL License (OpenSSL %s: ' % pins['openssl'],
                        'curl License (curl %s)' % pins['curl'],
                        'ICU License (ICU %s)' % pins['icu'],
                        'MariaDB Connector/C License (%s)' % mariadb,
                        'cairo License (cairo %(MAJOR)s.%(MINOR)s.%(MICRO)s, ' % cairo +
                        'with pixman %(MAJOR)s.%(MINOR)s.%(MICRO)s)' % pixman):
            self.assertTrue(any(h.startswith(heading) for h in headings), heading)

    def test_the_lgpl_parts_say_where_their_source_is(self):
        self.assertIn('its source is in thirdparty/libcairo', part('cairo'))
        self.assertIn("Its source, with OXTB7's changes, is in thirdparty/libmysql", part('MariaDB Connector/C'))
        # GTK's is in the licenses folder beside it (test_steamos.py and
        # test_freebsd_haiku.py hold those to it)
        self.assertIn('The licenses folder in each of those lib folders has their copyright notices, and says '
                      'where the source of each one is', part('GTK, Pango, gdk-pixbuf and ATK'))

    def test_no_library_is_under_version_2_of_the_gpl_alone(self):
        # Version 3, the engine's, cannot be put together with it: MySQL
        # Connector/C 6.0, the MySQL driver's library until 7.4.5, was.
        folder = os.path.join(ROOT, 'thirdparty')
        found = []
        for name in FOLDERS:
            for at, _, files in os.walk(os.path.join(folder, name)):
                for f in files:
                    if not f.endswith(('.c', '.cc', '.cpp', '.cxx', '.h', '.hpp', '.inc', '.m', '.mm')):
                        continue
                    rel = os.path.relpath(os.path.join(at, f), ROOT).replace(os.sep, '/')
                    if VERSION_2_ALONE.search(words(read(rel)[:8000])):
                        found.append(rel)
        self.assertEqual(found, [])


class TheOtherLicenceFiles(unittest.TestCase):

    def test_they_say_where_the_source_is(self):
        # the GPL asks for "clear directions" to it beside the programs;
        # LiveCode's files gave only LiveCode's own
        for name in ('Engine License.txt', 'IDE License.txt'):
            text = ' '.join(read('ide/Tools/' + name).split())
            self.assertIn('can be found at the tag of each release at: '
                          'https://github.com/SethMorrowSoftware/OXTB7 ', text, name)
            self.assertIn('https://github.com/livecode/livecode', text, name)


if __name__ == '__main__':
    unittest.main()
