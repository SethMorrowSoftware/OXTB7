"""The GitHub workflows' rules that a run would only show going wrong:
.github/workflows/release.yml and the build-*.yml it calls.

    python3 -m unittest discover -s tests/tools"""

import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORKFLOWS = os.path.join(ROOT, '.github', 'workflows')
BUILDS = ['linux', 'windows', 'mac', 'freebsd', 'haiku']


def read(name):
    with open(os.path.join(WORKFLOWS, name), encoding='utf-8') as f:
        return f.read()


def jobs(text):
    """{job id: its lines}, for the jobs: block (two-space job ids)"""
    body = text[text.index('\njobs:\n') + 7:]
    out, name = {}, None
    for line in body.splitlines():
        m = re.match(r'  ([A-Za-z0-9_-]+):\s*$', line)
        if m:
            name = m.group(1)
            out[name] = []
        elif name and line.strip() and not line.startswith('  #'):
            out[name].append(line)
    return out


class ReleaseWorkflowTest(unittest.TestCase):

    def setUp(self):
        self.text = read('release.yml')
        self.jobs = jobs(self.text)

    def test_every_platform_waits_for_the_check_and_is_skipped_by_it(self):
        # publishing a draft pushes its tag, which starts this workflow
        # again: 7.4.3's rebuilt every platform for nothing
        for name in BUILDS:
            lines = '\n'.join(self.jobs[name])
            self.assertIn('needs: check', lines, name)
            self.assertIn("if: needs.check.outputs.make == 'true'", lines, name)
            self.assertIn('uses: ./.github/workflows/build-%s.yml' % name, lines, name)

    def test_the_check_skips_only_a_pushed_tag_that_has_a_release(self):
        check = '\n'.join(self.jobs['check'])
        self.assertIn('make: ${{ steps.look.outputs.make }}', check)
        self.assertIn('[ "$GITHUB_EVENT_NAME" = push ] && gh release view "$TAG"', check)
        self.assertIn('echo make=false >> "$GITHUB_OUTPUT"', check)
        self.assertIn('echo make=true >> "$GITHUB_OUTPUT"', check)

    def test_the_draft_needs_every_platform(self):
        draft = '\n'.join(self.jobs['draft'])
        self.assertIn('needs: [ %s ]' % ', '.join(BUILDS), draft)
        self.assertIn('--draft', draft)

    def test_it_still_starts_from_a_tag_or_the_actions_tab(self):
        self.assertIn("tags: [ 'v*' ]", self.text)
        self.assertIn('workflow_dispatch:', self.text)


class BuildConcurrencyTest(unittest.TestCase):

    def test_a_release_and_ci_on_main_do_not_cancel_each_other(self):
        # a called workflow takes its caller's github.workflow, so a release
        # ("Release") and a push's CI ("Build (Linux)") get groups of their
        # own; with github.ref alone, 7.4.3's release cancelled main's CI
        names = sorted(os.path.basename(p) for p in glob.glob(os.path.join(WORKFLOWS, 'build-*.yml')))
        self.assertEqual(names, sorted('build-%s.yml' % b for b in BUILDS))
        for name in names:
            text = read(name)
            m = re.search(r'\nconcurrency:\n  group: (.+)\n  cancel-in-progress: true\n', text)
            self.assertTrue(m, name)
            self.assertIn('${{ github.workflow }}', m.group(1), name)
            self.assertIn('${{ github.ref }}', m.group(1), name)
            self.assertIn('workflow_call:', text, name)


if __name__ == '__main__':
    unittest.main()
