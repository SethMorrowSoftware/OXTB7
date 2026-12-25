"""The additional term under GPLv3 section 7(b) (ADDITIONAL-TERMS.md): the
file is there and says what it covers, LICENSE is unchanged, the notices
it asks to be kept are there and point to it (section 7 asks for "a notice
indicating where to find the applicable terms"), and the About box's text
(the Appropriate Legal Notices) carries the attribution it names.
"""
import hashlib
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TERMS = 'ADDITIONAL-TERMS.md'
URL = 'https://github.com/SethMorrowSoftware/OXTB7'
# LICENSE as LiveCode Community 7.1.4 shipped it (the GPLv3 with LiveCode
# Ltd's exception): the term goes beside it, never in it
LICENSE_SHA256 = '39dd7261696879ab18348b74cd872a5d1d50c41713505b2467f32ccc0bc99169'


def read(*parts):
    with open(os.path.join(ROOT, *parts), 'rb') as f:
        return f.read()


class TheTerms(unittest.TestCase):

    def test_the_terms_file_is_there_and_says_what_it_covers(self):
        text = read(TERMS).decode('utf-8')
        self.assertIn('section 7(b)', text)
        self.assertIn(URL, text)
        self.assertIn('OXTB7 contributors', text)
        # limited to the contributors' own material; LiveCode Ltd's and OXT
        # Lite 7's code, and the apps people make, are left alone
        self.assertIn('does **not** apply', text)
        self.assertIn("LiveCode Ltd's", text)
        self.assertIn('OXT Lite 7', text)
        self.assertIn('standalone application', text)
        for name in ('CREDITS.md', 'NOTICE-OF-MODIFICATIONS.md', 'LICENSE'):
            self.assertTrue(os.path.isfile(os.path.join(ROOT, name)), name)

    def test_licence_is_unchanged(self):
        # a Windows checkout may turn its line endings into CRLF
        data = read('LICENSE').replace(b'\r\n', b'\n')
        self.assertEqual(hashlib.sha256(data).hexdigest(), LICENSE_SHA256)

    def test_the_notices_point_to_the_terms(self):
        for parts in (('README.md',), ('CREDITS.md',), ('NOTICE-OF-MODIFICATIONS.md',),
                      ('ide', 'Tools', 'about.txt')):
            self.assertIn(TERMS.encode(), read(*parts), parts)

    def test_the_about_box_carries_the_attribution(self):
        lines = read('ide', 'Tools', 'about.txt').split(b'\r')
        self.assertEqual(lines[0], b'OXTB7')
        self.assertIn(b'OXTB7 is made by the OXTB7 and OXT-Beyond contributors: ' + URL.encode(), lines)
        self.assertTrue(any(b'section 7(b)' in line for line in lines))
        # the attribution is the community's
        self.assertNotIn(b'Seth Morrow', read(TERMS))

    def test_the_credits_lead_to_the_notice_of_modifications(self):
        # CREDITS.md says what OXT Lite 7 added; whose work it is stays in
        # the notice GPLv3 section 5(a) asks for
        credits = read('CREDITS.md')
        self.assertIn(b'## OXT Lite 7', credits)
        self.assertIn(b'](NOTICE-OF-MODIFICATIONS.md)', credits)
        notice = read('NOTICE-OF-MODIFICATIONS.md').decode('utf-8')
        self.assertRegex(notice, r"\w+ \w+'s \*\*OXT Lite 7\*\*")
        self.assertIn('section 5(a)', notice)

    def test_the_remote_mac_build_names_no_computer(self):
        script = read('build-remote-mac32.sh').decode('utf-8')
        self.assertIn('MAC_HOST="${MAC_HOST:?', script)
        self.assertNotRegex(script, r'\w+@\d+\.\d+')


if __name__ == '__main__':
    unittest.main()
