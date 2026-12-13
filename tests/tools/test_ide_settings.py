"""Settings the IDE ships with that must point at OXTB7's own places."""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


class IdeSettings(unittest.TestCase):
    def test_update_checker_reads_oxtb7_releases(self):
        # OXT Lite 7's feed (openxtalk.net) would offer its own Toolset to
        # OXTB7 users; the checker reads the latest OXTB7 release instead
        path = os.path.join(ROOT, 'ide', 'Tools', 'Toolset', 'updates', 'updateURL.txt')
        with open(path) as f:
            url = f.readline().strip()
        self.assertEqual(url, 'https://github.com/SethMorrowSoftware/OXTB7/releases/latest/download')

    def test_release_carries_the_build_number_the_checker_reads(self):
        with open(os.path.join(ROOT, '.github', 'workflows', 'release.yml')) as f:
            text = f.read()
        self.assertIn('dist/buildversion', text)
        with open(os.path.join(ROOT, 'version')) as f:
            self.assertTrue(re.search(r'^BUILD_REVISION = \d+$', f.read(), re.M))


if __name__ == '__main__':
    unittest.main()
