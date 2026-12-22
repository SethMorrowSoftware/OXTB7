"""What a visitor to the repository reads first: README.md, CHANGELOG.md,
CONTRIBUTING.md and SECURITY.md.

The README said "there is no OXTB7 release yet" four releases on, and the
contributing notes at the top of the repository were LiveCode Ltd's of
2015, which ask for a signed agreement with LiveCode and send pull
requests to LiveCode's repository.
"""

import os
import re
import unittest

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
PAGES = ('README.md', 'CHANGELOG.md', 'CONTRIBUTING.md', 'SECURITY.md')


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding='utf-8') as f:
        return f.read()


def version():
    m = re.search(r'(?m)^BUILD_SHORT_VERSION\s*=\s*(\S+)', read('version'))
    return tuple(int(n) for n in m.group(1).split('.'))


class FrontDoor(unittest.TestCase):
    def test_the_pages_are_there(self):
        for name in PAGES:
            self.assertTrue(os.path.isfile(os.path.join(ROOT, name)), name)

    def test_the_readme_says_oxtb7_is_released(self):
        text = read('README.md')
        self.assertNotIn('no OXTB7 release yet', text)
        self.assertNotIn('at the start of its work', text)
        for link in ('(CHANGELOG.md)', '(CONTRIBUTING.md)', '(SECURITY.md)', '(BUILDING.md)'):
            self.assertIn(link, text)

    def test_every_link_to_a_file_of_the_repository_leads_to_one(self):
        for name in PAGES + ('docs/history/README-LiveCode-7.md',):
            text = read(*name.split('/'))
            folder = os.path.dirname(os.path.join(ROOT, *name.split('/')))
            for target in re.findall(r'\]\(([^)#\s]+)(?:#[^)]*)?\)', text):
                if re.match(r'[a-z]+:', target):
                    continue
                if name.startswith('docs/history/') and target != 'HACKING.md':
                    continue    # LiveCode's README, kept as it was written
                self.assertTrue(os.path.exists(os.path.join(folder, target)), '%s: %s' % (name, target))

    def test_livecodes_contributing_notes_are_history(self):
        # at the top of the repository they read as OXTB7's own
        self.assertFalse(os.path.exists(os.path.join(ROOT, 'HACKING.md')))
        self.assertIn('Contributing to LiveCode', read('docs', 'history', 'HACKING.md'))
        text = read('CONTRIBUTING.md')
        self.assertIn('There is no contributor', text)
        self.assertNotIn('livecode.com', text)

    def test_the_contributing_notes_name_files_that_are_there(self):
        text = read('CONTRIBUTING.md')
        for path in re.findall(r'`((?:tools|tests|ide)/[^`\s*<]+)`', text):
            self.assertTrue(os.path.exists(os.path.join(ROOT, path)), path)

    def test_the_changelog_is_newest_first_and_not_ahead_of_the_version(self):
        heads = re.findall(r'(?m)^## (\d+)\.(\d+)\.(\d+) \((\d{4}-\d{2}-\d{2})\)$', read('CHANGELOG.md'))
        self.assertGreaterEqual(len(heads), 4)
        versions = [tuple(int(n) for n in h[:3]) for h in heads]
        self.assertEqual(versions, sorted(versions, reverse=True))
        dates = [h[3] for h in heads]
        self.assertEqual(dates, sorted(dates, reverse=True))
        self.assertLessEqual(versions[0], version())
        # every heading of a release is one of these: no other "## "
        self.assertEqual(len(heads), len(re.findall(r'(?m)^## ', read('CHANGELOG.md'))))

    def test_the_security_policy_asks_for_private_reports_here(self):
        text = read('SECURITY.md')
        self.assertIn('https://github.com/SethMorrowSoftware/OXTB7/security/advisories/new', text)
        self.assertNotIn('OpenXTalk-Beyond', text)


if __name__ == '__main__':
    unittest.main()
