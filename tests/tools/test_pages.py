"""The GitHub Pages site: tools/pages/build_pages.py and the workflow that
deploys it, .github/workflows/pages.yml.

    python3 -m unittest discover -s tests/tools"""

import json
import os
import re
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'pages'))
import build_pages  # noqa: E402

# (spelled as GitHub's own links spell it)
DL = 'https://github.com/SethMorrowSoftware/OXTB7/releases/download/'


def asset(tag, name, size=1000):
    return {'name': name, 'size': size, 'browser_download_url': DL + tag + '/' + name}


def release(tag, prerelease=False, draft=False, names=None, name=None):
    names = names if names is not None else ['OXTB7-windows-x64.zip', 'OXTB7-mac.zip', 'SHA256SUMS.txt']
    return {'tag_name': tag, 'name': name or 'OXTB7 ' + tag[1:], 'prerelease': prerelease, 'draft': draft,
            'published_at': '2026-12-14T00:06:45Z', 'assets': [asset(tag, n) for n in names]}


# as the repository's releases stood on 2026-12-20
TODAY = [release('v7.4.2', draft=True), release('v7.4.3'), release('v7.4.2'),
         release('prebuilts-3', prerelease=True), release('prebuilts-2', prerelease=True)]


class Picking(unittest.TestCase):

    def tags(self, releases):
        s, p = build_pages.pick(releases)
        return (s and s['tag_name'], p and p['tag_name'])

    def test_the_newest_stable_release_and_no_preview(self):
        # the prebuilts-* releases are the build's libraries, not OXTB7
        self.assertEqual(self.tags(TODAY), ('v7.4.3', None))

    def test_a_draft_never_counts(self):
        self.assertEqual(self.tags([release('v7.4.3'), release('v7.5.0', draft=True)]), ('v7.4.3', None))

    def test_a_newer_prerelease_is_offered_beside_it(self):
        self.assertEqual(self.tags(TODAY + [release('v7.5.0-rc.1', prerelease=True)]), ('v7.4.3', 'v7.5.0-rc.1'))

    def test_an_older_prerelease_is_not(self):
        self.assertEqual(self.tags(TODAY + [release('v7.4.3-rc.2', prerelease=True)]), ('v7.4.3', None))

    def test_versions_are_compared_as_numbers(self):
        self.assertEqual(self.tags([release('v7.4.10'), release('v7.4.9')]), ('v7.4.10', None))

    def test_a_prereleases_numbers_are_compared_as_numbers(self):
        self.assertEqual(self.tags([release('v7.4.3'), release('v7.5.0-rc.9', prerelease=True),
                                    release('v7.5.0-rc.10', prerelease=True)]), ('v7.4.3', 'v7.5.0-rc.10'))
        self.assertEqual(self.tags([release('v7.4.3'), release('v7.5.0-beta.3', prerelease=True),
                                    release('v7.5.0-rc.1', prerelease=True)]), ('v7.4.3', 'v7.5.0-rc.1'))
        # the release itself is newer than any of its pre-releases
        self.assertEqual(self.tags([release('v7.5.0'), release('v7.5.0-rc.10', prerelease=True)]), ('v7.5.0', None))

    def test_no_release_at_all(self):
        self.assertEqual(self.tags([release('prebuilts-1', prerelease=True)]), (None, None))


class Files(unittest.TestCase):

    def test_every_file_of_7_4_3_has_a_plain_name(self):
        names = ['OXTB7-freebsd-x86_64.tar.gz', 'OXTB7-haiku-x86_64.tar.gz', 'OXTB7-linux-arm.tar.gz',
                 'OXTB7-linux-arm64.tar.gz', 'OXTB7-linux-x86.tar.gz', 'OXTB7-linux-x86_64.tar.gz',
                 'OXTB7-mac.zip', 'OXTB7-runtimes.zip', 'OXTB7-windows-x64.zip', 'OXTB7-windows-x86.zip',
                 'SHA256SUMS.txt', 'buildversion']
        rows = build_pages.files(release('v7.4.3', names=names))
        # buildversion is the build's own and is not offered
        self.assertEqual(sorted(r[2] for r in rows), sorted(n for n in names if n != 'buildversion'))
        # every platform file is known: none lands under its bare name
        for group, label, name, _, _ in rows:
            self.assertNotEqual(label, name, name)
        # Windows first, the checksums last
        self.assertEqual(rows[0][2], 'OXTB7-windows-x64.zip')
        self.assertEqual(rows[-1][2], 'SHA256SUMS.txt')
        self.assertEqual([g for g in build_pages.GROUPS if g in set(r[0] for r in rows)],
                         list(dict.fromkeys(r[0] for r in rows)))

    def test_the_raspberry_pi_1_and_zero_have_a_file_of_their_own(self):
        # beside the other 32-bit ARM one, which does not start on them
        rows = build_pages.files(release('v7.4.6', names=[
            'OXTB7-linux-armv6.tar.gz', 'OXTB7-linux-arm.tar.gz', 'OXTB7-linux-x86_64.tar.gz']))
        self.assertEqual([r[2] for r in rows], ['OXTB7-linux-x86_64.tar.gz', 'OXTB7-linux-arm.tar.gz',
                                                'OXTB7-linux-armv6.tar.gz'])
        self.assertEqual({r[0] for r in rows}, {'Linux'})
        self.assertIn('Raspberry Pi 1 and Zero', rows[2][1])

    def test_the_repositorys_name_in_any_case(self):
        r = release('v7.4.3')
        r['assets'][0]['browser_download_url'] = r['assets'][0]['browser_download_url'].replace('OXTB7/', 'oxtb7/')
        self.assertEqual(len(build_pages.files(r)), 3)

    def test_an_unknown_file_is_offered_under_its_own_name(self):
        rows = build_pages.files(release('v7.4.3', names=['OXTB7-amiga.zip']))
        self.assertEqual(rows[0][:3], ('Other files', 'OXTB7-amiga.zip', 'OXTB7-amiga.zip'))

    def test_a_link_that_is_not_this_repositorys_release_file_is_refused(self):
        r = release('v7.4.3')
        r['assets'][0]['browser_download_url'] = 'https://example.com/OXTB7-windows-x64.zip'
        with self.assertRaises(build_pages.SiteError):
            build_pages.files(r)
        r['assets'][0]['browser_download_url'] = DL + 'v7.4.3/x"onmouseover="alert(1)'
        with self.assertRaises(build_pages.SiteError):
            build_pages.files(r)


class Site(unittest.TestCase):

    def setUp(self):
        self.out = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.out)

    def page(self):
        with open(os.path.join(self.out, 'index.html'), encoding='utf-8') as f:
            return f.read()

    def downloads(self):
        with open(os.path.join(self.out, 'downloads.json'), encoding='utf-8') as f:
            return json.load(f)

    def test_the_site_of_today(self):
        build_pages.build(TODAY, self.out)
        self.assertEqual(sorted(os.listdir(self.out)), ['downloads.json', 'index.html', 'oxtb7.png'])
        page = self.page()
        self.assertIn('Current release: OXTB7 7.4.3', page)
        self.assertNotIn('Preview:', page)
        self.assertIn('href="%sv7.4.3/OXTB7-windows-x64.zip"' % DL, page)
        self.assertIn('href="https://github.com/SethMorrowSoftware/OXTB7/releases/tag/v7.4.3"', page)
        # the User Guide that Help > User Guide opens, as GitHub shows it
        self.assertIn('href="https://github.com/SethMorrowSoftware/OXTB7/blob/main/'
                      'ide/Tools/Documentation/guide/user-guide.md">User Guide</a>', page)
        guide = os.path.join(ROOT, 'ide', 'Tools', 'Documentation', 'guide', 'user-guide.md')
        self.assertTrue(os.path.isfile(guide))
        self.assertEqual(list(self.downloads()), ['stable'])
        self.assertEqual(self.downloads()['stable']['tag'], 'v7.4.3')

    def test_both_choices_while_there_is_a_newer_preview(self):
        build_pages.build(TODAY + [release('v7.5.0-rc.1', prerelease=True)], self.out)
        page = self.page()
        self.assertLess(page.index('Current release: OXTB7 7.4.3'), page.index('Preview: OXTB7 7.5.0-rc.1'))
        self.assertEqual(sorted(self.downloads()), ['preview', 'stable'])

    def test_downloads_json_is_the_same_for_the_same_releases(self):
        # the workflow deploys only when it differs from the live site's
        build_pages.build(TODAY, self.out)
        first = self.downloads()
        build_pages.build(list(reversed(TODAY)), self.out)
        self.assertEqual(self.downloads(), first)
        build_pages.build(TODAY + [release('v7.4.4')], self.out)
        self.assertNotEqual(self.downloads(), first)

    def test_a_releases_words_are_escaped(self):
        build_pages.build([release('v7.4.3', name='<script>alert(1)</script>')], self.out)
        page = self.page()
        self.assertNotIn('<script>alert', page)
        self.assertIn('&lt;script&gt;alert(1)&lt;/script&gt;', page)

    def test_no_release_yet(self):
        build_pages.build([], self.out)
        self.assertIn('There is no release yet', self.page())
        self.assertEqual(self.downloads(), {})

    def test_the_command(self):
        src = os.path.join(self.out, 'releases.json')
        with open(src, 'w') as f:
            json.dump(TODAY, f)
        self.assertEqual(build_pages.main(['build_pages.py', src, os.path.join(self.out, 'site')]), 0)
        bad = [release('v7.4.3')]
        bad[0]['assets'][0]['browser_download_url'] = 'https://example.com/x.zip'
        with open(src, 'w') as f:
            json.dump(bad, f)
        self.assertEqual(build_pages.main(['build_pages.py', src, os.path.join(self.out, 'bad')]), 1)
        self.assertFalse(os.path.exists(os.path.join(self.out, 'bad', 'index.html')))


class Workflow(unittest.TestCase):

    def setUp(self):
        with open(os.path.join(ROOT, '.github', 'workflows', 'pages.yml'), encoding='utf-8') as f:
            self.text = f.read()

    def test_it_never_runs_on_a_pull_request(self):
        on = self.text[self.text.index('\non:\n'):self.text.index('\npermissions:\n')]
        self.assertNotIn('pull_request', on)
        self.assertIn('schedule:', on)
        self.assertIn('workflow_dispatch:', on)

    def test_only_the_deploy_job_may_write_and_only_to_pages(self):
        self.assertRegex(self.text, r'\npermissions:\n  contents: read\n')
        site = self.text[self.text.index('\n  site:\n'):self.text.index('\n  deploy:\n')]
        deploy = self.text[self.text.index('\n  deploy:\n'):]
        self.assertNotIn('write', site)
        self.assertIn('permissions:\n      pages: write\n      id-token: write\n', deploy)
        self.assertNotIn('contents: write', deploy)
        self.assertNotIn('actions/checkout', deploy)

    def test_a_schedule_deploys_only_what_changed(self):
        self.assertIn('if [ "$GITHUB_EVENT_NAME" != schedule ]; then', self.text)
        self.assertIn("if: ${{ needs.site.outputs.changed == 'true' }}", self.text)
        self.assertIn('tools/pages/build_pages.py "$RUNNER_TEMP/releases.json" "$RUNNER_TEMP/site"', self.text)


if __name__ == '__main__':
    unittest.main()
