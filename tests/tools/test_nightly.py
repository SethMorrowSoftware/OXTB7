"""The nightly build (tools/ci/nightly.py, .github/workflows/nightly.yml).

The cutoff takes main's newest commit only when a build uses something
that changed since the published nightly, starts the builds that commit
has none of, and records it in a draft; the plan publishes only when every
platform has a passed build of that commit (or of an earlier one from
which only files that build leaves out changed), never of a later one, and
runs a failed or cancelled build's failed jobs again once; and the nightly
is never taken for a release (its tag does not begin with v). GitHub's
answers are faked below.

    python3 -m unittest discover -s tests/tools
"""

import argparse
import base64
import datetime
import os
import re
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORKFLOWS = os.path.join(ROOT, '.github', 'workflows')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'pages'))

import nightly  # noqa: E402

HEAD = 'c0ffee' + '0' * 34      # main's newest commit, the night's
DOCS = 'd0c500' + '0' * 34      # an earlier commit: only documentation since
OLD = 'bead00' + '0' * 34       # an earlier commit: the engine changed since
LATER = 'fade00' + '0' * 34     # a commit after the cutoff
LAST = '1a5700' + '0' * 34      # the published nightly's commit
CUT = '2026-12-21T06:23Z'
NOW = datetime.datetime(2026, 12, 21, 6, 23, tzinfo=datetime.timezone.utc)

ARTIFACTS = dict((wf, list(names)) for _, wf, names in nightly.PLATFORMS)
VERSION = ('BUILD_REVISION = 10060\nBUILD_SHORT_VERSION = 7.4.4\n'
           'BUILD_LONG_VERSION = 7.4.4.10060\n')


def read(name):
    with open(os.path.join(WORKFLOWS, name), encoding='utf-8') as f:
        return f.read()


def run(rid, sha, event='push', conclusion='success', status='completed', attempt=1):
    return {'id': rid, 'head_sha': sha, 'event': event, 'conclusion': conclusion, 'status': status,
            'run_attempt': attempt}


def release(rid, tag, commit, draft=False, created='2026-12-21T06:23:00Z', cut=CUT):
    return {'id': rid, 'tag_name': tag, 'draft': draft, 'created_at': created,
            'body': nightly.mark(commit, cut) + '\n\ntext'}


class FakeGitHub(object):
    """GitHub's answers for repository o/r."""

    def __init__(self, head=HEAD, runs=None, compare=None, releases=(), artifacts=None,
                 version=VERSION):
        self.head = head
        self.runs = runs or {}
        self.compare = {
            '%s...%s' % (DOCS, HEAD): ('ahead', ['README.md', 'docs/guide.md']),
            '%s...%s' % (OLD, HEAD): ('ahead', ['engine/src/stack.cpp']),
            '%s...%s' % (LATER, HEAD): ('behind', []),
        }
        self.compare.update(compare or {})
        self.releases = list(releases)
        self.artifacts = artifacts or {}
        self.version = version
        self.asked = []

    def workflow_of(self, rid):
        for wf, runs in self.runs.items():
            if any(r['id'] == rid for r in runs):
                return wf
        return None

    def __call__(self, path):
        self.asked.append(path)
        if path == 'repos/o/r/commits/main':
            head = self.head
            if isinstance(head, list):
                head = self.head.pop(0) if len(self.head) > 1 else self.head[0]
            return {'sha': head} if head else None
        if path.startswith('repos/o/r/releases?'):
            return list(self.releases)
        m = re.match(r'^repos/o/r/actions/workflows/([\w.-]+)/runs\?', path)
        if m:
            return {'workflow_runs': self.runs.get(m.group(1), [])}
        m = re.match(r'^repos/o/r/actions/runs/(\d+)/artifacts', path)
        if m:
            rid = int(m.group(1))
            names = self.artifacts.get(rid, ARTIFACTS.get(self.workflow_of(rid), []))
            return {'artifacts': [{'name': n, 'expired': False} for n in names]}
        if path.startswith('repos/o/r/compare/'):
            answer = self.compare.get(path[len('repos/o/r/compare/'):])
            if answer is None:
                return None
            status, files = answer
            return {'status': status, 'files': [{'filename': f} for f in files]}
        if path.startswith('repos/o/r/contents/version?ref='):
            return {'encoding': 'base64', 'content': base64.b64encode(self.version.encode()).decode()}
        return None


def every_platform(sha=HEAD):
    return dict((wf, [run(i + 1, sha)]) for i, (_, wf, _) in enumerate(nightly.PLATFORMS))


class Writes(object):
    def __init__(self, answer=None):
        self.calls = []
        self.answer = answer if answer is not None else {'id': 99}

    def __call__(self, method, path, fields=None):
        self.calls.append((method, path, fields))
        return self.answer


def args(**kw):
    defaults = {'repo': 'o/r', 'dry_run': False}
    defaults.update(kw)
    return argparse.Namespace(**defaults)


class PathsIgnore(unittest.TestCase):

    def test_every_build_s_list_is_read(self):
        # the build workflows write it inline: [ '*.md', 'docs/**', 'plans/**' ]
        for wf, ignore in nightly.ignore_lists().items():
            self.assertIn('*.md', ignore, wf)
            self.assertIn('docs/**', ignore, wf)

    def test_matching(self):
        ignore = ['*.md', 'docs/**']
        self.assertTrue(nightly.matches('README.md', ignore))
        self.assertTrue(nightly.matches('docs/a/b.txt', ignore))
        self.assertFalse(nightly.matches('engine/README.md', ignore))
        self.assertFalse(nightly.matches('engine/src/stack.cpp', ignore))

    def test_a_block_list_too(self):
        d = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, d)
        path = os.path.join(d, 'w.yml')
        with open(path, 'w') as f:
            f.write("on:\n  push:\n    paths-ignore:\n      # docs\n      - '*.md'\n      - 'docs/**'\n"
                    "    branches: [ main ]\n")
        self.assertEqual(nightly.paths_ignore(path), ['*.md', 'docs/**'])


class TheCutoff(unittest.TestCase):

    def decide(self, api):
        return nightly.decide_cutoff(api, 'o/r', nightly.ignore_lists())

    def cut(self, api, dry_run=False, start_ok=True):
        writes, started = Writes(), []

        def start(repo, wf, branch):
            started.append(wf)
            return start_ok
        status, why = nightly.cutoff(args(dry_run=dry_run), api=api, write=writes, start=start, now=NOW)
        return status, why, writes.calls, started

    def test_the_first_nightly(self):
        sha, why = self.decide(FakeGitHub())
        self.assertEqual(sha, HEAD)
        self.assertIn('no nightly is published yet', why[0])

    def test_a_nightly_of_the_commit_already(self):
        sha, _ = self.decide(FakeGitHub(releases=[release(1, 'nightly-2026-12-20-0623', HEAD)]))
        self.assertIsNone(sha)

    def test_documentation_alone_makes_no_new_nightly(self):
        api = FakeGitHub(releases=[release(1, 'nightly-2026-12-20-0623', LAST)],
                         compare={'%s...%s' % (LAST, HEAD): ('ahead', ['README.md', 'docs/a.md', 'plans/b'])})
        sha, why = self.decide(api)
        self.assertIsNone(sha)
        self.assertIn('only files that no build uses', why[0])

    def test_a_change_a_build_uses_makes_one(self):
        api = FakeGitHub(releases=[release(1, 'nightly-2026-12-20-0623', LAST)],
                         compare={'%s...%s' % (LAST, HEAD): ('ahead', ['README.md', 'engine/src/w32dc.cpp'])})
        sha, why = self.decide(api)
        self.assertEqual(sha, HEAD)
        self.assertIn('engine/src/w32dc.cpp', why[0])
        self.assertNotIn('README.md', why[0])

    def test_a_question_github_does_not_answer_makes_one(self):
        sha, why = self.decide(FakeGitHub(releases=[release(1, 'nightly-2026-12-20-0623', LAST)]))
        self.assertEqual(sha, HEAD)
        self.assertIn('could not all be read', why[0])

    def test_an_unreadable_main_fails_the_cutoff_so_it_stays_owed(self):
        status, _, writes, started = self.cut(FakeGitHub(head=None))
        self.assertEqual((status, writes, started), (1, [], []))

    def test_nothing_due_changes_nothing(self):
        status, _, writes, started = self.cut(FakeGitHub(releases=[release(7, 'nightly-2026-12-20-0623', HEAD)]))
        self.assertEqual((status, writes, started), (0, [], []))

    def test_pushes_built_everything_so_it_starts_nothing_and_records_the_night(self):
        older = release(7, 'nightly-2026-12-20-0623', OLD, draft=True)
        status, why, writes, started = self.cut(FakeGitHub(runs=every_platform(), releases=[older]))
        self.assertEqual((status, started), (0, []))
        # the older night waiting for its builds is given up, with its tag
        self.assertEqual([w[:2] for w in writes], [
            ('DELETE', 'repos/o/r/releases/7'),
            ('DELETE', 'repos/o/r/git/refs/tags/nightly-2026-12-20-0623'),
            ('DELETE', 'repos/o/r/git/refs/tags/nightly-2026-12-21-0623'),
            ('POST', 'repos/o/r/git/refs'),
            ('POST', 'repos/o/r/releases')])
        # the tag is made here, at the night's commit while it is main's newest
        self.assertEqual(writes[3][2], {'ref': 'refs/tags/nightly-2026-12-21-0623', 'sha': HEAD})
        fields = writes[4][2]
        self.assertEqual((fields['tag_name'], fields['target_commitish']), ('nightly-2026-12-21-0623', HEAD))
        self.assertIs(fields['draft'], True)
        self.assertIs(fields['prerelease'], True)
        self.assertEqual(nightly.marked(fields), (HEAD, CUT))

    def test_starts_a_build_the_commit_has_none_of(self):
        runs = every_platform()
        # the Haiku build of the commit was cancelled by a newer push that
        # was then reverted, say: it has no build
        runs['build-haiku.yml'] = [run(5, HEAD, conclusion='cancelled'), run(4, OLD)]
        status, _, _, started = self.cut(FakeGitHub(runs=runs))
        self.assertEqual((status, started), (0, ['build-haiku.yml']))

    def test_none_when_only_ignored_files_changed_since_a_build(self):
        runs = every_platform()
        runs['build-mac.yml'] = [run(6, DOCS)]
        _, _, _, started = self.cut(FakeGitHub(runs=runs))
        self.assertEqual(started, [])

    def test_a_build_whose_packages_are_gone_is_built_again(self):
        # GitHub keeps a build's packages for 30 days: the plan would never
        # take that run, so the cutoff starts a new build of the commit
        api = FakeGitHub(runs=every_platform(), artifacts={2: []})
        status, _, _, started = self.cut(api)
        self.assertEqual((status, started), (0, ['build-mac.yml']))
        runs = every_platform()
        runs['build-mac.yml'] = [run(7, DOCS)]
        _, _, _, started = self.cut(FakeGitHub(runs=runs, artifacts={7: ['other']}))
        self.assertEqual(started, ['build-mac.yml'])

    def test_a_dry_run_changes_nothing(self):
        status, why, writes, started = self.cut(FakeGitHub(), dry_run=True)
        self.assertEqual((status, writes, started), (0, [], []))
        self.assertTrue(any('dry run: build-mac.yml would be started' in w for w in why))
        self.assertTrue(any('dry run: the tag and draft nightly-2026-12-21-0623' in w for w in why))

    def test_main_moving_while_builds_start_makes_the_newer_commit_the_night_s(self):
        runs = every_platform()
        runs['build-mac.yml'] = [run(3, OLD)]
        heads = [HEAD] * 6 + [LATER]
        status, why, writes, _ = self.cut(FakeGitHub(head=heads, runs=runs))
        self.assertEqual(status, 0)
        self.assertTrue(any('main moved to %s' % LATER[:10] in w for w in why))
        self.assertEqual(writes[-1][2]['target_commitish'], LATER)

    def test_main_still_moving_after_every_round_records_nothing(self):
        commits = ['%02x' % i + '0' * 38 for i in range(1, 60)]
        status, why, writes, _ = self.cut(FakeGitHub(head=commits))
        self.assertEqual(status, 1)
        self.assertEqual([w for w in writes if w[0] == 'POST'], [])

    def test_no_tag_no_draft(self):
        class Refusing(Writes):
            def __call__(self, method, path, fields=None):
                self.calls.append((method, path, fields))
                return None if path.endswith('/git/refs') else self.answer
        writes = Refusing()
        status, why = nightly.cutoff(args(), api=FakeGitHub(runs=every_platform()), write=writes,
                                     start=lambda *a: True, now=NOW)
        self.assertEqual(status, 1)
        self.assertNotIn('repos/o/r/releases', [w[1] for w in writes.calls if w[0] == 'POST'])

    def test_github_refusing_a_build_fails_the_run(self):
        status, _, _, _ = self.cut(FakeGitHub(), start_ok=False)
        self.assertEqual(status, 1)

    def test_never_a_release_s_tag(self):
        # a v tag is never deleted, whatever a draft says
        writes = Writes()
        self.assertFalse(nightly.delete_tag(writes, 'o/r', 'v7.4.4'))
        self.assertEqual(writes.calls, [])


def utc(text):
    return datetime.datetime.strptime(text, '%Y-%m-%dT%H:%M').replace(tzinfo=datetime.timezone.utc)


def cutoff_run(rid, started, conclusion='success', status='completed', event='schedule'):
    return {'id': rid, 'event': event,
            'jobs': [{'name': "Is the night's cutoff owed", 'started_at': started,
                      'conclusion': 'success', 'status': 'completed'},
                     {'name': nightly.CUTOFF_JOB, 'started_at': started, 'conclusion': conclusion,
                      'status': status}]}


class NightlyRuns(object):
    def __init__(self, runs):
        self.runs = runs
        self.asked = []

    def __call__(self, path):
        self.asked.append(path)
        if path.startswith('repos/o/r/actions/workflows/nightly.yml/runs?'):
            if self.runs is None:
                return None
            return {'workflow_runs': [dict((k, v) for k, v in r.items() if k != 'jobs') for r in self.runs]}
        m = re.match(r'^repos/o/r/actions/runs/(\d+)/jobs', path)
        if m:
            for r in self.runs or []:
                if r['id'] == int(m.group(1)):
                    return {'jobs': r['jobs']}
        return None


class TheNightsCutoffIsOwed(unittest.TestCase):

    NOW = utc('2026-12-21T14:57')

    def test_the_night_begins_at_the_cutoff_time(self):
        self.assertEqual(nightly.night_start(utc('2026-12-21T14:57')), utc('2026-12-21T06:23'))
        self.assertEqual(nightly.night_start(utc('2026-12-21T06:22')), utc('2026-12-20T06:23'))

    def test_owed_when_no_cutoff_ran_tonight(self):
        api = NightlyRuns([cutoff_run(1, '2026-12-20T15:12:30Z', event='workflow_dispatch'),
                           cutoff_run(2, '2026-12-21T07:13:40Z', conclusion='skipped')])
        self.assertTrue(nightly.owed(api, 'o/r', self.NOW)[0])
        self.assertIn('branch=main', api.asked[0])

    def test_not_owed_once_a_cutoff_passed_or_runs_tonight(self):
        self.assertFalse(nightly.owed(NightlyRuns([cutoff_run(3, '2026-12-21T07:46:57Z')]), 'o/r', self.NOW)[0])
        api = NightlyRuns([cutoff_run(3, '2026-12-21T14:57:10Z', conclusion=None, status='in_progress')])
        self.assertFalse(nightly.owed(api, 'o/r', self.NOW)[0])

    def test_this_run_and_pull_requests_do_not_count(self):
        api = NightlyRuns([cutoff_run(7, '2026-12-21T14:57:30Z', conclusion=None, status='in_progress'),
                           cutoff_run(8, '2026-12-21T09:00:00Z', event='pull_request')])
        self.assertTrue(nightly.owed(api, 'o/r', self.NOW, this_run='7')[0])

    def test_owed_when_github_does_not_say(self):
        self.assertTrue(nightly.owed(NightlyRuns(None), 'o/r', self.NOW)[0])

    def test_cutoff_if_due_takes_none_when_one_was_taken(self):
        write = Writes()
        a = args(if_due=True)
        status, why = nightly.cutoff(a, api=NightlyRuns([cutoff_run(3, '2026-12-21T07:46:57Z')]),
                                     write=write, start=lambda *x: True, now=self.NOW)
        self.assertEqual((status, write.calls, a.taken), (0, [], False))


class FindingTheBuilds(unittest.TestCase):

    def find(self, api, wf='build-windows.yml', retry=None):
        return nightly.find_build(api, 'o/r', wf, ARTIFACTS[wf], HEAD, nightly.ignore_lists()[wf], retry)

    def test_a_passed_build_of_the_commit(self):
        self.assertEqual(self.find(FakeGitHub(runs={'build-windows.yml': [run(5, HEAD)]}))[:2], ('ready', 5))

    def test_one_of_an_earlier_commit_with_only_documentation_since(self):
        self.assertEqual(self.find(FakeGitHub(runs={'build-windows.yml': [run(5, DOCS)]}))[:2], ('ready', 5))

    def test_never_one_of_a_later_commit(self):
        api = FakeGitHub(runs={'build-windows.yml': [run(6, LATER), run(5, HEAD)]})
        self.assertEqual(self.find(api)[:2], ('ready', 5))
        self.assertEqual(self.find(FakeGitHub(runs={'build-windows.yml': [run(6, LATER)]}))[0], 'none')

    def test_nor_one_of_a_commit_before_a_change_it_uses(self):
        self.assertEqual(self.find(FakeGitHub(runs={'build-windows.yml': [run(5, OLD)]}))[0], 'none')

    def test_a_build_still_running_is_waited_for(self):
        api = FakeGitHub(runs={'build-haiku.yml': [run(5, HEAD, conclusion=None, status='in_progress')]})
        self.assertEqual(self.find(api, 'build-haiku.yml')[:2], ('waiting', 5))

    def test_a_failed_or_cancelled_build_is_run_again_once(self):
        for conclusion, said in (('failure', 'failed'), ('cancelled', 'was cancelled')):
            asked = []
            api = FakeGitHub(runs={'build-windows.yml': [run(5, HEAD, conclusion=conclusion)]})
            state, rid, why = self.find(api, retry=lambda r: asked.append(r) or True)
            self.assertEqual((state, rid, asked), ('waiting', 5, [5]))
            self.assertIn('run 5 %s; its failed jobs run again (attempt 2)' % said, why)

    def test_never_a_second_time(self):
        asked = []
        api = FakeGitHub(runs={'build-windows.yml': [run(5, HEAD, conclusion='failure', attempt=2)]})
        self.assertEqual(self.find(api, retry=lambda r: asked.append(r) or True)[:2], ('failed', 5))
        self.assertEqual(asked, [])

    def test_not_when_github_refuses_nor_without_retry(self):
        api = FakeGitHub(runs={'build-windows.yml': [run(5, HEAD, conclusion='failure')]})
        self.assertEqual(self.find(api, retry=lambda r: False)[0], 'failed')
        self.assertEqual(self.find(api)[0], 'failed')

    def test_pull_requests_runs_are_not_main_s_builds(self):
        api = FakeGitHub(runs={'build-windows.yml': [run(5, HEAD, event='pull_request')]})
        self.assertEqual(self.find(api)[0], 'none')

    def test_packages_gone_are_not_taken(self):
        api = FakeGitHub(runs={'build-linux.yml': [run(5, HEAD)]}, artifacts={5: ['OXTB7-linux-x86_64']})
        state, _, why = self.find(api, 'build-linux.yml')
        self.assertEqual(state, 'none')
        self.assertIn('no longer has OXTB7-linux-arm64', why)


class ThePlan(unittest.TestCase):

    def test_ready_when_every_platform_has_its_build(self):
        draft = release(9, 'nightly-2026-12-21-0623', HEAD, draft=True)
        outputs, _ = nightly.plan(args(), api=FakeGitHub(runs=every_platform(), releases=[draft]))
        self.assertEqual(outputs['ready'], 'true')
        self.assertEqual((outputs['draft'], outputs['draft-tag'], outputs['commit'], outputs['cutoff']),
                         ('9', 'nightly-2026-12-21-0623', HEAD, CUT))
        self.assertEqual(outputs['version'], '7.4.4.10060')
        self.assertEqual([outputs['%s-run' % p] for p, _, _ in nightly.PLATFORMS], ['1', '2', '3', '4', '5'])
        self.assertEqual(outputs['failed'], 'false')

    def test_a_failed_build_is_said_and_run_again_with_retry(self):
        runs = every_platform()
        runs['build-freebsd.yml'] = [run(4, HEAD, conclusion='failure')]
        draft = release(9, 'nightly-2026-12-21-0623', HEAD, draft=True)
        outputs, _ = nightly.plan(args(), api=FakeGitHub(runs=runs, releases=[draft]), write=Writes())
        self.assertEqual((outputs['ready'], outputs['failed']), ('false', 'true'))
        writes = Writes(answer={})
        outputs, why = nightly.plan(args(retry=True), api=FakeGitHub(runs=runs, releases=[draft]), write=writes)
        self.assertEqual(writes.calls, [('POST', 'repos/o/r/actions/runs/4/rerun-failed-jobs', None)])
        self.assertEqual((outputs['ready'], outputs['failed']), ('false', 'false'))
        self.assertIn('FreeBSD: run 4 failed; its failed jobs run again (attempt 2)', why)

    def test_not_ready_without_the_version(self):
        draft = release(9, 'nightly-2026-12-21-0623', HEAD, draft=True)
        outputs, _ = nightly.plan(args(), api=FakeGitHub(runs=every_platform(), releases=[draft], version='x'))
        self.assertEqual(outputs['ready'], 'false')

    def test_nothing_waiting(self):
        others = [release(1, 'nightly-2026-12-20-0623', LAST), release(2, 'v7.4.4', HEAD, draft=True)]
        outputs, why = nightly.plan(args(), api=FakeGitHub(runs=every_platform(), releases=others))
        self.assertEqual(outputs, {'ready': 'false'})


class TheFiles(unittest.TestCase):

    def setUp(self):
        self.dir = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.dir)
        self.artifacts = os.path.join(self.dir, 'artifacts')
        for platform, _, names in nightly.PLATFORMS:
            for artifact in names:
                os.makedirs(os.path.join(self.artifacts, artifact))
                with open(os.path.join(self.artifacts, artifact, nightly.package_name(platform, artifact)),
                          'w') as f:
                    f.write(artifact)

    def test_every_package_in_one_folder(self):
        out = os.path.join(self.dir, 'out')
        self.assertEqual(nightly.assemble(self.artifacts, out, log=lambda *a: None), [])
        names = sorted(os.listdir(out))
        self.assertEqual(len(names), 10)
        for name in ('OXTB7-windows-x64.zip', 'OXTB7-mac.zip', 'OXTB7-linux-arm.tar.gz',
                     'OXTB7-linux-armv6.tar.gz', 'OXTB7-freebsd-x86_64.tar.gz', 'OXTB7-haiku-x86_64.tar.gz'):
            self.assertIn(name, names)

    def test_a_missing_or_extra_file_is_refused(self):
        shutil.rmtree(os.path.join(self.artifacts, 'OXTB7-linux-arm64'))
        with open(os.path.join(self.artifacts, 'OXTB7-mac', 'stray.txt'), 'w') as f:
            f.write('x')
        out = os.path.join(self.dir, 'out')
        problems = nightly.assemble(self.artifacts, out, log=lambda *a: None)
        self.assertEqual(len(problems), 2, problems)
        self.assertFalse(os.path.exists(out))

    def test_a_lone_artifact_unpacked_straight_into_the_path(self):
        # download-artifact with a pattern that matches one artifact puts
        # its file in the path itself, not in a folder of its name: the
        # first nightly (2026-12-21) said macOS, FreeBSD and Haiku were
        # "not downloaded"
        for artifact in ('OXTB7-mac', 'OXTB7-freebsd-x86_64', 'OXTB7-haiku-x86_64'):
            folder = os.path.join(self.artifacts, artifact)
            for name in os.listdir(folder):
                shutil.move(os.path.join(folder, name), os.path.join(self.artifacts, name))
            os.rmdir(folder)
        out = os.path.join(self.dir, 'out')
        self.assertEqual(nightly.assemble(self.artifacts, out, log=lambda *a: None), [])
        self.assertEqual(len(os.listdir(out)), 10)

    def test_a_package_downloaded_twice_is_refused(self):
        shutil.copy(os.path.join(self.artifacts, 'OXTB7-mac', 'OXTB7-mac.zip'), self.artifacts)
        problems = nightly.assemble(self.artifacts, os.path.join(self.dir, 'out'), log=lambda *a: None)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn('downloaded 2 times', problems[0])

    def test_the_upload_is_held_to_the_folder(self):
        out = os.path.join(self.dir, 'out')
        nightly.assemble(self.artifacts, out, log=lambda *a: None)
        for extra in (nightly.RUNTIMES, nightly.SUMS):
            with open(os.path.join(out, extra), 'w') as f:
                f.write(extra)
        lines = ['%s\t%d\tuploaded' % (n, os.path.getsize(os.path.join(out, n))) for n in os.listdir(out)]
        self.assertEqual(nightly.check_uploaded(out, '\n'.join(lines)), [])
        self.assertTrue(nightly.check_uploaded(out, '\n'.join(lines[1:])))
        self.assertTrue(nightly.check_uploaded(out, '\n'.join(lines + ['x.zip\t1\tuploaded'])))
        bad = [lines[0].replace('uploaded', 'starter')] + lines[1:]
        self.assertTrue(nightly.check_uploaded(out, '\n'.join(bad)))

    def test_the_notes(self):
        runs = dict((p, str(i)) for i, (p, _, _) in enumerate(nightly.PLATFORMS))
        text = nightly.notes(HEAD, CUT, '7.4.4.10060', runs, 'https://github.com', 'o/r',
                             generated='* a fix', sums='abc  OXTB7-mac.zip')
        self.assertEqual(nightly.marked({'body': text}), (HEAD, CUT))
        self.assertIn('not a release', text)
        self.assertIn('Haiku: [run 4](https://github.com/o/r/actions/runs/4)', text)
        self.assertIn('## Changes since the last release', text)
        self.assertIn('abc  OXTB7-mac.zip', text)


class Retiring(unittest.TestCase):

    def test_the_older_nightlies_go_with_their_tags_but_the_one_before(self):
        found = [release(1, 'nightly-2026-12-19-0623', OLD, cut='2026-12-19T06:23Z'),
                 release(2, 'nightly-2026-12-20-0623', LAST, cut='2026-12-20T06:23Z'),
                 release(3, 'nightly-2026-12-21-0623', HEAD, cut='2026-12-21T06:23Z'),
                 {'id': 4, 'tag_name': 'v7.4.3', 'draft': False, 'body': ''}]
        writes = Writes()
        status, _ = nightly.retire(FakeGitHub(releases=found), writes, 'o/r', '3')
        self.assertEqual(status, 0)
        self.assertEqual([w[:2] for w in writes.calls], [
            ('DELETE', 'repos/o/r/releases/1'),
            ('DELETE', 'repos/o/r/git/refs/tags/nightly-2026-12-19-0623')])

    def test_nothing_goes_unless_the_new_one_is_out(self):
        writes = Writes()
        status, _ = nightly.retire(FakeGitHub(releases=[]), writes, 'o/r', '3')
        self.assertEqual((status, writes.calls), (1, []))


class TheWorkflow(unittest.TestCase):

    def setUp(self):
        self.text = read('nightly.yml')

    def test_the_schedule_is_the_cutoff_time(self):
        self.assertIn("- cron: '%d %d * * *'" % (nightly.CUTOFF_AT[1], nightly.CUTOFF_AT[0]), self.text)
        self.assertIn("- cron: '53 * * * *'", self.text)

    def test_every_build_wakes_it(self):
        for _, wf, _ in nightly.PLATFORMS:
            name = re.search(r'^name: (.+)$', read(wf), re.M).group(1)
            self.assertIn('"%s"' % name, self.text, wf)

    def test_the_cutoff_job_s_name(self):
        self.assertIn("name: %s\n" % nightly.CUTOFF_JOB, self.text)

    def test_every_platform_is_downloaded_and_named_in_the_runs(self):
        for platform, _, _ in nightly.PLATFORMS:
            self.assertIn('run-id: ${{ steps.plan.outputs.%s-run }}' % platform, self.text)
            self.assertIn('%s=${{ steps.plan.outputs.%s-run }}' % (platform, platform), self.text)

    def test_it_builds_nothing_and_makes_no_tag_when_publishing(self):
        self.assertNotIn('uses: ./.github/workflows/build-', self.text)
        publish = self.text[self.text.index('  publish:'):]
        self.assertNotIn('git/refs', publish)
        self.assertNotIn('git tag', publish)

    def test_published_as_a_pre_release_never_the_latest(self):
        self.assertIn('-F draft=false -F prerelease=true', self.text)
        self.assertIn('-f make_latest=false', self.text)

    def test_a_pull_request_is_a_dry_run(self):
        self.assertIn("DRY_RUN: ${{ github.event_name == 'pull_request' && '--dry-run' || '' }}", self.text)
        self.assertIn("RETRY: ${{ github.event_name != 'pull_request' && '--retry' || '' }}", self.text)

    def test_runtimes_and_sums_as_a_release_has(self):
        self.assertIn('python3 tools/runtimes.py "$out" "$out/%s"' % nightly.RUNTIMES, self.text)
        self.assertIn('> %s' % nightly.SUMS, self.text)
        self.assertIn('dist/%s' % nightly.RUNTIMES, read('release.yml'))
        self.assertIn('> %s' % nightly.SUMS, read('release.yml'))


class NeverARelease(unittest.TestCase):

    def test_the_tag_does_not_begin_with_v(self):
        self.assertFalse(nightly.TAG_PREFIX.startswith('v'))
        self.assertIn("tags: [ 'v*' ]", read('release.yml'))

    def test_the_download_pages_do_not_offer_it(self):
        import build_pages
        nightly_release = {'tag_name': 'nightly-2026-12-21-0623', 'draft': False, 'prerelease': True,
                           'name': 'Nightly', 'assets': []}
        stable, preview = build_pages.pick([nightly_release])
        self.assertIsNone(stable)
        self.assertIsNone(preview)

    def test_a_release_s_notes_start_at_the_last_v_release(self):
        # left to GitHub, a release's list of changes could start at a nightly
        text = read('release.yml')
        self.assertIn('startswith("v")', text)
        self.assertIn('--notes-start-tag "$prev"', text)


if __name__ == '__main__':
    unittest.main()
