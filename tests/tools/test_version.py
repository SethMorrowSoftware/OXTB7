"""The version file is consistent, and the server smoke test expects the
version it says: python3 -m unittest discover -s tests/tools

A release bumps `version` by hand. Its six lines must agree with each other,
and `tests/smoke/server-smoke.expected` (line 2, the engine's `the version`)
must name the same short version, or the release's smoke test fails on
every platform after the builds have run."""

import os
import re
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..')


def read_version(path=os.path.join(ROOT, 'version')):
    fields = {}
    with open(path, encoding='utf-8') as f:
        for line in f:
            m = re.match(r'^(\w+)\s*=\s*(\S+)\s*$', line)
            if m:
                fields[m.group(1)] = m.group(2)
    return fields


class VersionFile(unittest.TestCase):
    def setUp(self):
        self.v = read_version()

    def test_has_every_field(self):
        for key in ('BUILD_REVISION', 'BUILD_MAJOR_VERSION', 'BUILD_MINOR_VERSION',
                    'BUILD_POINT_VERSION', 'BUILD_SHORT_VERSION', 'BUILD_LONG_VERSION'):
            self.assertIn(key, self.v)

    def test_short_version_is_its_parts(self):
        v = self.v
        self.assertEqual(v['BUILD_SHORT_VERSION'], '%s.%s.%s' % (
            v['BUILD_MAJOR_VERSION'], v['BUILD_MINOR_VERSION'], v['BUILD_POINT_VERSION']))

    def test_long_version_is_short_and_revision(self):
        v = self.v
        self.assertEqual(v['BUILD_LONG_VERSION'],
                         '%s.%s' % (v['BUILD_SHORT_VERSION'], v['BUILD_REVISION']))

    def test_still_the_7_engine(self):
        # OXTB7 is LiveCode 7.1.4 based; a 7.4.x number keeps the IDE's
        # update checker and the pages' version order working
        self.assertEqual(self.v['BUILD_MAJOR_VERSION'], '7')
        self.assertGreaterEqual(int(self.v['BUILD_REVISION']), 10060)

    def test_server_smoke_expects_this_version(self):
        with open(os.path.join(ROOT, 'tests', 'smoke', 'server-smoke.expected'),
                  encoding='utf-8') as f:
            lines = f.read().splitlines()
        self.assertEqual(lines[1], self.v['BUILD_SHORT_VERSION'])


if __name__ == '__main__':
    unittest.main()
