#!/usr/bin/env python3
"""The nightly build: main as it stood at the night's cutoff, for every
platform OXTB7 builds, published as a pre-release "nightly-<date>-<time>",
which replaces the one before.

  python3 tools/ci/nightly.py due --repo OWNER/NAME [--output FILE]
  python3 tools/ci/nightly.py cutoff --repo OWNER/NAME [--dry-run] [--if-due]
  python3 tools/ci/nightly.py plan --repo OWNER/NAME [--retry] [--output FILE]
  python3 tools/ci/nightly.py assemble --artifacts DIR --out DIR
  python3 tools/ci/nightly.py check-uploaded --dir DIR --assets FILE
  python3 tools/ci/nightly.py notes --repo OWNER/NAME --commit SHA --cutoff WHEN
      --version V --runs windows=ID,mac=ID,... --out FILE [--generated FILE]
      [--sums FILE]
  python3 tools/ci/nightly.py retire --repo OWNER/NAME --keep ID

.github/workflows/nightly.yml runs these. It is the nightly of OXT-Beyond
and OXT-Beyond Experimental (their tools/ci/nightly.py), made for OXTB7's
builds. Nothing here builds anything: the nightly is made of the packages
that main's own builds made and tested (build-windows.yml, build-mac.yml,
build-linux.yml, build-freebsd.yml, build-haiku.yml), the same packages a
release draft holds (release.yml), with OXTB7-runtimes.zip gathered from
them as a release's is (tools/runtimes.py).

due, and cutoff --if-due: GitHub keeps its schedules as it pleases (in
OXT-Beyond the 06:23 run did not come at all on 2026-12-13 and 2026-12-14),
so every run of the workflow on main, whatever started it, asks whether the
night's cutoff is still owed: it is when no cutoff job has passed (or is
running) since the night began, at the most recent CUTOFF_AT. The run that
finds it owed takes it, and the cutoff job asks again once it holds the
cutoff's lock, so two runs that both found it owed take it once.

cutoff takes the commit main points at as the night's commit, and

  - does nothing when the published nightly is of that commit already, or
    when every file that changed since it is one that every build leaves
    out (their paths-ignore lists: the Markdown, docs/ and plans/);
  - otherwise starts each platform's build of main that it has none of
    (a push to main starts all five, so in practice none), makes the tag
    "nightly-<date>-<time>" at the night's commit, and records the commit
    in a draft release under that tag, which only the maintainers see.
    That draft is the night's whole state: it replaces any older one (and
    its tag), so a night whose builds never passed is given up when the
    next night's cutoff comes.

    The tag is made now, while the commit is main's newest, and never by
    the publish run: GitHub refuses the workflow's token a tag at an older
    commit when main has changed workflow files since (HTTP 403, OXT-Beyond's
    first nightlies, 2026-12-11).

plan reads the draft and looks, for each platform, for a passed run of its
build on main of the night's commit, or of an earlier commit from which
only files that build leaves out changed, that still has its packages. It
writes ready=true and those runs when every platform has one. With --retry
(every run on main, never a pull request's) a build of the night's commit
that failed or was cancelled on its first attempt has its failed jobs run
again once (RETRIES), and the night waits for that attempt: a check that
failed by chance, or a build a newer push to main cancelled (the builds'
concurrency groups cancel an older run of main), then costs the night a few
hours and not a day. A build that fails again is given up.

assemble checks that each platform's packages are there, one file each,
and puts them in one folder. check-uploaded holds the release's assets to
that folder. notes writes the nightly's notes. retire deletes the
published nightlies but the newest two, with their tags.

The nightly is never an OXTB7 release: its tag begins "nightly-", never v,
so release.yml does not start, the download pages (tools/pages/build_pages.py)
take only v tags, and the IDE's Check for Updates reads the latest release,
which a pre-release never is.

Standard library only, with the gh command (GH_TOKEN).
"""

import argparse
import base64
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))

TAG_PREFIX = 'nightly-'
NIGHTLY_PAGE = '%s/%s/releases?q=nightly&expanded=true'
BRANCH = 'main'
MARK = re.compile(r'<!-- nightly: commit=([0-9a-f]{40}) cutoff=(\S+) -->')
# (platform, its build workflow, the artifacts of its packages: each holds
# one file, the artifact's name with the extension)
PLATFORMS = (
    ('windows', 'build-windows.yml', ('OXTB7-windows-x64', 'OXTB7-windows-x86')),
    ('mac', 'build-mac.yml', ('OXTB7-mac',)),
    ('linux', 'build-linux.yml', ('OXTB7-linux-x86_64', 'OXTB7-linux-arm64',
                                  'OXTB7-linux-x86', 'OXTB7-linux-arm',
                                  'OXTB7-linux-armv6')),
    ('freebsd', 'build-freebsd.yml', ('OXTB7-freebsd-x86_64',)),
    ('haiku', 'build-haiku.yml', ('OXTB7-haiku-x86_64',)),
)
ARTIFACTS = tuple(a for _, _, names in PLATFORMS for a in names)
TITLES = {'windows': 'Windows', 'mac': 'macOS', 'linux': 'Linux', 'freebsd': 'FreeBSD',
          'haiku': 'Haiku'}
# the zip formats; a tar keeps the executable bits the others need
ZIPPED = ('windows', 'mac')
RUNTIMES = 'OXTB7-runtimes.zip'
SUMS = 'SHA256SUMS.txt'
# the runs of a build that a build of main is: a push's, or one by hand
EVENTS = ('push', 'workflow_dispatch')
NOT_BUILT = ('cancelled', 'skipped')
RUNS = 30
# the night begins at the cutoff time, UTC (nightly.yml's first schedule;
# test_nightly.py holds the two together)
CUTOFF_AT = (6, 23)
WORKFLOW = 'nightly.yml'
CUTOFF_JOB = "Take the night's cutoff"
EARLY = datetime.timedelta(hours=1)
RUN_PAGES = 5
ROUNDS = 3
# GitHub's comparison lists at most this many files
COMPARE_FILES = 300
# How many times a failed or cancelled build of the night's commit has its
# failed jobs run again before the night is given up
RETRIES = 1
# the published nightlies that stay: the new one and the one before
KEPT = 2


def log(text=''):
    print(text, flush=True)


# --- GitHub ---------------------------------------------------------------

def gh_api(path):
    """GitHub's answer to GET path (gh api), as JSON; None when it gives
    none."""
    try:
        out = subprocess.run(['gh', 'api', '-H', 'Accept: application/vnd.github+json', path],
                             capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired) as e:
        log('gh api %s: %s' % (path, e))
        return None
    if out.returncode != 0:
        log('gh api %s: %s' % (path, (out.stderr or out.stdout).strip()[:300]))
        return None
    try:
        return json.loads(out.stdout)
    except ValueError:
        return None


def gh_write(method, path, fields=None):
    """GitHub's answer to METHOD path with the JSON fields, or None when it
    refuses."""
    command = ['gh', 'api', '-X', method, '-H', 'Accept: application/vnd.github+json', path]
    if fields is not None:
        command += ['--input', '-']
    try:
        out = subprocess.run(command, input=json.dumps(fields) if fields is not None else None,
                             capture_output=True, text=True, timeout=120)
    except (OSError, subprocess.TimeoutExpired) as e:
        log('gh api -X %s %s: %s' % (method, path, e))
        return None
    if out.returncode != 0:
        log('gh api -X %s %s: %s' % (method, path, (out.stderr or out.stdout).strip()[:300]))
        return None
    try:
        return json.loads(out.stdout) if out.stdout.strip() else {}
    except ValueError:
        return {}


def start_build(repo, workflow, branch, tries=3, sleep=time.sleep):
    """Starts the workflow on the branch (workflow_dispatch); whether
    GitHub took it."""
    command = ['gh', 'api', '-X', 'POST', 'repos/%s/actions/workflows/%s/dispatches' % (repo, workflow),
               '-f', 'ref=%s' % branch]
    for attempt in range(1, tries + 1):
        try:
            out = subprocess.run(command, capture_output=True, text=True, timeout=60)
            said = (out.stderr or out.stdout).strip()
            if out.returncode == 0:
                return True
        except (OSError, subprocess.TimeoutExpired) as e:
            said = str(e)
        log('gh api POST .../%s/dispatches (try %d of %d): %s' % (workflow, attempt, tries, said[:300]))
        if attempt < tries:
            sleep(attempt * 5)
    return False


# --- paths filters ----------------------------------------------------------

def glob_regex(pattern):
    """A paths filter's pattern as a regular expression: ** is any
    characters, / among them; * and ? are any characters and one character
    but /."""
    out, i = [], 0
    while i < len(pattern):
        if pattern.startswith('**/', i):
            out.append('(?:.*/)?')
            i += 3
        elif pattern.startswith('**', i):
            out.append('.*')
            i += 2
        elif pattern[i] == '*':
            out.append('[^/]*')
            i += 1
        elif pattern[i] == '?':
            out.append('[^/]')
            i += 1
        else:
            out.append(re.escape(pattern[i]))
            i += 1
    return re.compile('^%s$' % ''.join(out))


def matches(path, patterns):
    """Whether a paths filter of these patterns takes the file path."""
    taken = False
    for pattern in patterns:
        leave = pattern.startswith('!')
        if glob_regex(pattern[1:] if leave else pattern).match(path):
            taken = not leave
    return taken


def paths_ignore(path):
    """The first paths-ignore list of the workflow file at path, written
    inline ([ '*.md', 'docs/**' ]) or as a block of `- '...'` lines."""
    with open(path, encoding='utf-8') as f:
        lines = f.read().splitlines()
    for i, line in enumerate(lines):
        m = re.match(r'^\s*paths-ignore:\s*(.*?)\s*$', line)
        if not m:
            continue
        rest = m.group(1)
        if rest.startswith('['):
            return [x[1] for x in re.findall(r'''(['"])(.+?)\1''', rest)]
        patterns = []
        for text in lines[i + 1:]:
            text = text.strip()
            if not text or text.startswith('#'):
                continue
            item = re.match(r'''^-\s+(['"])(.+)\1\s*$''', text)
            if not item:
                break
            patterns.append(item.group(2))
        return patterns
    return []


def ignore_lists(repo=REPO):
    """{workflow: its paths-ignore list}."""
    return dict((wf, paths_ignore(os.path.join(repo, '.github', 'workflows', wf)))
                for _, wf, _ in PLATFORMS)


def uses(files, ignore):
    """The files a build with this paths-ignore list uses."""
    return sorted(set(p for p in files if not matches(p, ignore)))


def names(paths, most=5):
    shown = ', '.join(paths[:most])
    return shown + (' and %d more' % (len(paths) - most) if len(paths) > most else '')


# --- releases -------------------------------------------------------------

def mark(commit, cutoff):
    return '<!-- nightly: commit=%s cutoff=%s -->' % (commit, cutoff)


def marked(release):
    """(commit, cutoff) that a release's notes name, or None."""
    m = MARK.search((release or {}).get('body') or '')
    return (m.group(1), m.group(2)) if m else None


def is_nightly_tag(tag):
    return (tag or '').startswith(TAG_PREFIX)


def drafts(api, repo):
    """The nightly drafts, newest first; None when the releases could not
    be read."""
    answer = api('repos/%s/releases?per_page=100' % repo)
    if not isinstance(answer, list):
        return None
    found = [r for r in answer if r.get('draft') and is_nightly_tag(r.get('tag_name')) and marked(r)]
    return sorted(found, key=lambda r: r.get('created_at') or '', reverse=True)


def published_all(api, repo):
    """The published nightlies, newest cutoff first; None when the
    releases could not be read."""
    answer = api('repos/%s/releases?per_page=100' % repo)
    if not isinstance(answer, list):
        return None
    found = [r for r in answer if not r.get('draft') and is_nightly_tag(r.get('tag_name')) and marked(r)]
    return sorted(found, key=lambda r: marked(r)[1], reverse=True)


def published(api, repo):
    found = published_all(api, repo)
    return found[0] if found else None


def comparison(api, repo, base, head):
    """('same'|'ahead'|'other', files): how head stands to base, and the
    files changed from base to head when head is ahead of it (None when
    GitHub does not say all of them)."""
    if base == head:
        return 'same', []
    answer = api('repos/%s/compare/%s...%s' % (repo, base, head))
    if not isinstance(answer, dict):
        return 'other', None
    status = answer.get('status')
    if status == 'identical':
        return 'same', []
    if status != 'ahead':
        return 'other', None
    files = answer.get('files')
    if not isinstance(files, list) or len(files) >= COMPARE_FILES:
        return 'ahead', None
    out = []
    for f in files:
        out.append(f['filename'])
        if f.get('previous_filename'):
            out.append(f['previous_filename'])
    return 'ahead', out


# --- due ------------------------------------------------------------------

def night_start(now):
    """When the night that NOW is in began: the most recent CUTOFF_AT."""
    start = now.replace(hour=CUTOFF_AT[0], minute=CUTOFF_AT[1], second=0, microsecond=0)
    return start if now >= start else start - datetime.timedelta(days=1)


def when_of(text):
    try:
        return datetime.datetime.strptime(text or '', '%Y-%m-%dT%H:%M:%SZ').replace(
            tzinfo=datetime.timezone.utc)
    except ValueError:
        return None


def stamp(moment):
    return moment.strftime('%Y-%m-%dT%H:%M:%SZ')


def owed(api, repo, now, this_run=None):
    """(owed, why): whether no cutoff job of this workflow on main has
    passed, or is running, since the night began (this run's own left
    out). When GitHub does not say, it is owed: a second cutoff in a night
    replaces the first's draft, while a missing one is a night without a
    nightly."""
    start = night_start(now)
    since = stamp(start - EARLY).replace(':', '%3A')
    for page in range(1, RUN_PAGES + 1):
        answer = api('repos/%s/actions/workflows/%s/runs?branch=%s&created=%%3E%%3D%s&per_page=100&page=%d'
                     % (repo, WORKFLOW, BRANCH, since, page))
        runs = answer.get('workflow_runs') if isinstance(answer, dict) else None
        if not isinstance(runs, list):
            return True, ['GitHub did not list the runs since %s: the night\'s cutoff is taken to be owed'
                          % stamp(start)]
        for r in runs:
            if r.get('event') == 'pull_request' or str(r.get('id')) == str(this_run or ''):
                continue
            jobs = api('repos/%s/actions/runs/%s/jobs?per_page=100' % (repo, r.get('id')))
            jobs = jobs.get('jobs') if isinstance(jobs, dict) else None
            if not isinstance(jobs, list):
                return True, ['GitHub did not list the jobs of run %s: the night\'s cutoff is taken to be owed'
                              % r.get('id')]
            for job in jobs:
                if job.get('name') != CUTOFF_JOB:
                    continue
                began = when_of(job.get('started_at'))
                if began is None or began < start:
                    continue
                if job.get('conclusion') == 'success' or job.get('status') == 'in_progress':
                    return False, ['the night that began %s has its cutoff: run %s (%s, %s)'
                                   % (stamp(start), r.get('id'), r.get('event'),
                                      job.get('conclusion') or job.get('status'))]
        if len(runs) < 100:
            break
    return True, ['no cutoff has been taken since the night began, %s: it is owed' % stamp(start)]


# --- cutoff ---------------------------------------------------------------

def decide_cutoff(api, repo, ignores):
    """(commit, why): the night's commit when a nightly is due; None when
    none is; False when main could not be read."""
    head = api('repos/%s/commits/%s' % (repo, BRANCH))
    if not isinstance(head, dict) or not head.get('sha'):
        return False, ['%s\'s newest commit could not be read: no cutoff now' % BRANCH]
    sha = head['sha']
    last = marked(published(api, repo))
    if not last:
        return sha, ['no nightly is published yet: tonight\'s is %s' % sha[:10]]
    state, files = comparison(api, repo, last[0], sha)
    if state == 'same':
        return None, ['the nightly is of %s already, main\'s newest commit' % sha[:10]]
    if state == 'ahead' and files is not None:
        used = sorted(set(p for wf in ignores for p in uses(files, ignores[wf])))
        if not used:
            return None, ['since the nightly\'s %s, main changed only files that no build uses (%s): '
                          'no new nightly' % (last[0][:10], names(sorted(set(files))) or 'none')]
        return sha, ['%s changed since the nightly\'s %s: tonight\'s is %s'
                     % (names(used), last[0][:10], sha[:10])]
    return sha, ['the change since the nightly\'s %s could not all be read: tonight\'s is %s'
                 % (last[0][:10], sha[:10])]


def missing_packages(api, repo, run_id, artifacts):
    """The artifacts the run no longer has (GitHub keeps a build's
    packages for 30 days); every one of them when it cannot say."""
    have = api('repos/%s/actions/runs/%s/artifacts?per_page=100' % (repo, run_id))
    present = set(a.get('name') for a in (have or {}).get('artifacts', []) if not a.get('expired'))
    return [a for a in artifacts if a not in present]


def needs_build(api, repo, workflow, ignore, artifacts=()):
    """(start, why): whether main's newest commit has no build of the
    workflow yet, started as main's are and not cancelled, nor one of an
    earlier commit from which only files the build leaves out changed. A
    run that passed counts only while it still has its packages: the plan
    would not take one without them, and nothing else would start one."""
    head = api('repos/%s/commits/%s' % (repo, BRANCH))
    if not isinstance(head, dict) or not head.get('sha'):
        return True, ['%s\'s newest commit could not be read: the build starts' % BRANCH]
    sha = head['sha']
    answer = api('repos/%s/actions/workflows/%s/runs?branch=%s&per_page=%d' % (repo, workflow, BRANCH, RUNS))
    if not isinstance(answer, dict) or not isinstance(answer.get('workflow_runs'), list):
        return True, ['the runs could not be read: the build starts']
    built = [r for r in answer['workflow_runs']
             if r.get('event') in EVENTS and r.get('conclusion') not in NOT_BUILT
             and not (r.get('conclusion') == 'success' and missing_packages(api, repo, r.get('id'), artifacts))]
    for r in built:
        if r.get('head_sha') == sha:
            return False, ['%s has its build already: run %s (%s)'
                           % (sha[:10], r.get('id'), r.get('conclusion') or r.get('status'))]
    if not built:
        return True, ['no build in its newest %d runs: the build starts' % RUNS]
    base = built[0].get('head_sha') or ''
    state, files = comparison(api, repo, base, sha) if base else ('other', None)
    if state != 'ahead' or files is None:
        return True, ['what changed since %s could not all be read: the build starts' % (base[:10] or '?')]
    if not uses(files, ignore):
        return False, ['since %s (run %s), only files the build leaves out changed'
                       % (base[:10], built[0].get('id'))]
    return True, ['%s changed since %s: the build starts' % (names(uses(files, ignore)), base[:10])]


def delete_tag(write, repo, tag, quiet=False):
    """Delete a nightly's tag (never any other); True when GitHub did."""
    if not is_nightly_tag(tag):
        return False
    if write('DELETE', 'repos/%s/git/refs/tags/%s' % (repo, tag)) is None:
        if not quiet:
            log('::warning::could not delete the tag %s' % tag)
        return False
    return True


def cutoff(args, api=gh_api, write=gh_write, start=start_build, now=None):
    if getattr(args, 'if_due', False):
        due, why = owed(api, args.repo, now or datetime.datetime.now(datetime.timezone.utc),
                        os.environ.get('GITHUB_RUN_ID'))
        for line in why:
            log(line)
        if not due:
            why.append('no cutoff: the night\'s was taken by another run')
            args.taken = False
            return 0, why
    ignores = ignore_lists()
    sha, why = decide_cutoff(api, args.repo, ignores)
    for line in why:
        log(line)
    if sha is False:
        # failed, so that the cutoff stays owed and a later run takes it
        log('::error::%s' % why[-1])
        return 1, why
    if not sha:
        return 0, why
    status = 0
    # A dispatch builds the branch, not a commit: when main moves while
    # this runs, the newer commit becomes the night's and its builds are
    # looked at again
    for attempt in range(1, ROUNDS + 1):
        for platform, wf, artifacts in PLATFORMS:
            go, reasons = needs_build(api, args.repo, wf, ignores[wf], artifacts)
            for line in reasons:
                log('%s: %s' % (wf, line))
            if not go:
                continue
            if args.dry_run:
                why.append('dry run: %s would be started on %s' % (wf, BRANCH))
            elif start(args.repo, wf, BRANCH):
                why.append('started %s on %s' % (wf, BRANCH))
            else:
                why.append('GitHub did not start %s on %s' % (wf, BRANCH))
                log('::error::%s' % why[-1])
                status = 1
        head = api('repos/%s/commits/%s' % (args.repo, BRANCH))
        now_sha = head.get('sha') if isinstance(head, dict) else None
        if not now_sha or now_sha == sha:
            break
        if attempt == ROUNDS:
            why.append('main is still moving (now %s) after %d rounds: no nightly is recorded now'
                       % (now_sha[:10], ROUNDS))
            log('::error::%s' % why[-1])
            return 1, why
        why.append('main moved to %s while the builds were started: it is the night\'s commit instead'
                   % now_sha[:10])
        log(why[-1])
        sha = now_sha
    moment = now or datetime.datetime.now(datetime.timezone.utc)
    when = moment.strftime('%Y-%m-%dT%H:%MZ')
    # the time too: a second cutoff on one day must not take the tag of a
    # nightly published that day
    tag = TAG_PREFIX + moment.strftime('%Y-%m-%d-%H%M')
    old = drafts(api, args.repo) or []
    if args.dry_run:
        why.append('dry run: the tag and draft %s would record %s (cutoff %s), replacing %d older'
                   % (tag, sha[:10], when, len(old)))
        return status, why
    for draft in old:
        if write('DELETE', 'repos/%s/releases/%s' % (args.repo, draft['id'])) is None:
            log('::warning::could not delete the older nightly draft %s' % draft['id'])
        elif draft.get('tag_name') != tag:
            delete_tag(write, args.repo, draft.get('tag_name'))
    delete_tag(write, args.repo, tag, quiet=True)
    if write('POST', 'repos/%s/git/refs' % args.repo, {'ref': 'refs/tags/' + tag, 'sha': sha}) is None:
        why.append('::error::the tag %s could not be made at %s' % (tag, sha[:10]))
        log(why[-1])
        return 1, why
    made = write('POST', 'repos/%s/releases' % args.repo, {
        'tag_name': tag, 'target_commitish': sha, 'name': 'Nightly %s' % when[:10],
        'body': mark(sha, when) + '\n\nWaiting for the builds of this commit.\n',
        'draft': True, 'prerelease': True})
    if not made or not made.get('id'):
        why.append('::error::the draft %s could not be made' % tag)
        log(why[-1])
        return 1, why
    why.append('the draft %s (%s) records %s, cut off at %s' % (tag, made['id'], sha[:10], when))
    log(why[-1])
    return status, why


# --- retire ---------------------------------------------------------------

def retire(api, write, repo, keep):
    """Delete the published nightlies but KEEP (a release id) and the
    newest others up to KEPT, each with its tag. (status, why)."""
    found = published_all(api, repo)
    if found is None:
        return 1, ['::warning::the releases could not be read: the older nightlies stay']
    kept = [r for r in found if str(r['id']) == str(keep)]
    if not kept:
        return 1, ['::warning::the nightly %s is not among the published ones: nothing was deleted' % keep]
    why = []
    staying = kept + [r for r in found if str(r['id']) != str(keep)][:KEPT - 1]
    for r in found:
        if r in staying:
            continue
        if write('DELETE', 'repos/%s/releases/%s' % (repo, r['id'])) is None:
            why.append('::warning::the older nightly %s (%s) could not be deleted' % (r['tag_name'], r['id']))
            continue
        why.append('deleted the older nightly %s' % r['tag_name'])
        if all(r['tag_name'] != k['tag_name'] for k in staying) and not delete_tag(write, repo, r['tag_name']):
            why.append('::warning::its tag %s stays' % r['tag_name'])
    return 0, why


# --- plan -----------------------------------------------------------------

def find_build(api, repo, wf, artifacts, commit, ignore, retry=None):
    """(state, run id, why) of the platform's build of the commit: 'ready',
    'waiting' (one has not finished, or retry ran the newest failed one
    again), 'failed' or 'none'. retry(run id) runs a failed run's failed
    jobs again and says whether GitHub took it; it is asked only of the
    newest failed run, and only while it has run fewer than RETRIES + 1
    times."""
    answer = api('repos/%s/actions/workflows/%s/runs?branch=%s&per_page=%d' % (repo, wf, BRANCH, RUNS))
    if not isinstance(answer, dict) or not isinstance(answer.get('workflow_runs'), list):
        return 'none', None, 'the runs of %s could not be read' % wf
    known = {}
    busy = failed = None
    skipped = []
    # newest first, as GitHub lists them
    for run in answer['workflow_runs']:
        if run.get('event') not in EVENTS:
            continue
        sha = run.get('head_sha') or ''
        if sha not in known:
            state, files = comparison(api, repo, sha, commit)
            if state == 'same':
                known[sha] = 'same'
            elif state == 'other':
                known[sha] = 'later'      # after the cutoff, or not main's line
            elif files is None or uses(files, ignore):
                known[sha] = 'older'
            else:
                known[sha] = 'same'       # only files this build leaves out changed
        if known[sha] == 'later':
            continue
        if known[sha] == 'older':
            break                         # every run below is older still
        if run.get('status') != 'completed':
            busy = busy or run.get('id')
            continue
        if run.get('conclusion') != 'success':
            failed = failed or run
            continue
        missing = missing_packages(api, repo, run['id'], artifacts)
        if missing:
            skipped.append('run %s no longer has %s' % (run['id'], ', '.join(missing)))
            continue
        return 'ready', run['id'], 'run %s, of %s' % (run['id'], sha[:10])
    if busy:
        return 'waiting', busy, 'run %s has not finished' % busy
    if failed:
        attempt = failed.get('run_attempt') or 1
        if retry is not None and attempt <= RETRIES and retry(failed['id']):
            return 'waiting', failed['id'], 'run %s %s; its failed jobs run again (attempt %d)' % (
                failed['id'], 'was cancelled' if failed.get('conclusion') == 'cancelled' else 'failed',
                attempt + 1)
        return 'failed', failed['id'], 'run %s failed' % failed['id']
    return 'none', None, '; '.join(skipped) or 'no build of %s on %s yet' % (commit[:10], BRANCH)


VERSION_RE = re.compile(r'^\d+\.\d+\.\d+(\.\d+)?$')


def version_at(api, repo, commit):
    """BUILD_LONG_VERSION of the version file at the commit (7.4.4.10060)."""
    answer = api('repos/%s/contents/version?ref=%s' % (repo, commit))
    if not isinstance(answer, dict) or answer.get('encoding') != 'base64':
        return None
    text = base64.b64decode(answer.get('content') or '').decode('utf-8', 'replace')
    m = re.search(r'^BUILD_LONG_VERSION\s*=\s*(\S+)\s*$', text, re.M)
    return m.group(1) if m and VERSION_RE.match(m.group(1)) else None


def plan(args, api=gh_api, write=gh_write):
    """(outputs, why)."""
    found = drafts(api, args.repo)
    if found is None:
        return {'ready': 'false'}, ['the releases could not be read']
    if not found:
        return {'ready': 'false'}, ['no nightly is waiting for its builds']
    draft = found[0]
    commit, when = marked(draft)
    why = ['the draft %s waits for the builds of %s (cutoff %s)' % (draft['tag_name'], commit[:10], when)]
    ignores = ignore_lists()
    outputs = {'draft': str(draft['id']), 'draft-tag': draft['tag_name'], 'commit': commit, 'cutoff': when}
    ready, failed, retry = True, False, None
    if getattr(args, 'retry', False):
        def retry(run_id):
            return write('POST', 'repos/%s/actions/runs/%s/rerun-failed-jobs' % (args.repo, run_id)) is not None
    for platform, wf, artifacts in PLATFORMS:
        state, run_id, said = find_build(api, args.repo, wf, artifacts, commit, ignores[wf], retry)
        if retry is not None and 'run again' in said:
            log('::notice::the %s build of the nightly\'s commit: %s' % (TITLES[platform], said))
        why.append('%s: %s' % (TITLES[platform], said))
        outputs['%s-run' % platform] = str(run_id or '')
        ready = ready and state == 'ready'
        if state == 'failed':
            failed = True
            log('::warning::the %s build of the nightly\'s commit failed (%s); the nightly waits for '
                'the next night' % (TITLES[platform], said))
    version = version_at(api, args.repo, commit)
    if not version:
        why.append('the version file of %s could not be read' % commit[:10])
        ready = False
    outputs['version'] = version or ''
    outputs['ready'] = 'true' if ready else 'false'
    outputs['failed'] = 'true' if failed else 'false'
    why.append('ready to publish' if ready else 'not ready yet')
    return outputs, why


# --- assemble, check-uploaded and notes -----------------------------------

def package_name(platform, artifact):
    return artifact + ('.zip' if platform in ZIPPED else '.tar.gz')


def assemble(artifacts_dir, out, log=log):
    """Problems (empty when every package is in out). Each package must
    be found once under artifacts_dir, and nothing else. Where it lies
    does not matter: download-artifact puts an artifact in a folder of its
    own name when a pattern matches several, but straight into the path
    when it matches one (the macOS, FreeBSD and Haiku packages; the first
    nightly, 2026-12-21, found them "not downloaded")."""
    problems = []
    found = []
    seen = {}
    for folder, _, files in os.walk(artifacts_dir):
        for name in files:
            seen.setdefault(name, []).append(os.path.join(folder, name))
    wanted = set()
    for platform, _, artifacts in PLATFORMS:
        for artifact in artifacts:
            want = package_name(platform, artifact)
            wanted.add(want)
            paths = seen.get(want, [])
            if not paths:
                problems.append('%s: %s was not downloaded' % (artifact, want))
            elif len(paths) > 1:
                problems.append('%s: %s was downloaded %d times' % (artifact, want, len(paths)))
            elif not os.path.getsize(paths[0]):
                problems.append('%s: %s is empty' % (artifact, want))
            else:
                found.append(paths[0])
    for name in sorted(set(seen) - wanted):
        problems.append('%s is not a package the nightly takes' % name)
    if problems:
        return problems
    if os.path.isdir(out) and os.listdir(out):
        return ['%s is not empty' % out]
    os.makedirs(out, exist_ok=True)
    for path in found:
        shutil.copy2(path, os.path.join(out, os.path.basename(path)))
        log('%-28s %d bytes' % (os.path.basename(path), os.path.getsize(path)))
    return []


def expected_files():
    """Every file a nightly holds."""
    return sorted([package_name(p, a) for p, _, arts in PLATFORMS for a in arts] + [RUNTIMES, SUMS])


def check_uploaded(folder, assets):
    """Problems: the release's assets (name, size, state lines) against the
    folder's files, which must be every file a nightly holds."""
    problems = []
    local = sorted(os.listdir(folder))
    if local != expected_files():
        problems.append('the folder holds %s, not %s' % (', '.join(local), ', '.join(expected_files())))
    uploaded = {}
    for line in assets.splitlines():
        parts = line.split('\t')
        if len(parts) >= 3:
            uploaded[parts[0]] = (parts[1], parts[2])
    for name in local:
        if name not in uploaded:
            problems.append('%s was not uploaded' % name)
            continue
        size, state = uploaded.pop(name)
        if state != 'uploaded' or size != str(os.path.getsize(os.path.join(folder, name))):
            problems.append('%s is %s, %s bytes; here it is %d bytes'
                            % (name, state, size, os.path.getsize(os.path.join(folder, name))))
    for name in sorted(uploaded):
        problems.append('%s is in the release and was not checked' % name)
    return problems


def notes(commit, when, version, runs, server, repo, generated='', sums=''):
    """The nightly's notes (Markdown); runs: {platform: run id}."""
    url = '%s/%s' % (server, repo)
    out = [mark(commit, when), '',
           '**A nightly build of OXTB7, not a release.** It is main as it stood at the night\'s '
           'cutoff, %s UTC: everything merged by then, up to commit [%s](%s/commit/%s).'
           % (when.replace('T', ' ').rstrip('Z'), commit[:10], url, commit),
           '',
           'Nothing was built for it: these are the packages that main\'s own builds made and tested, '
           'the ones a release would take. '
           + ', '.join('%s: [run %s](%s/actions/runs/%s)' % (TITLES[p], runs[p], url, runs[p])
                       for p, _, _ in PLATFORMS) + '.',
           '',
           'Its version file says %s. A nightly is for trying fixes before they are released; it has '
           'had less testing than a release, and Check for Updates never offers one. For OXTB7 '
           'itself, take a release whose tag begins with v. Each night\'s nightly replaces the one '
           'before; the newest is always at %s.' % (version, NIGHTLY_PAGE % (server, repo)),
           '']
    if generated.strip():
        out += ['## Changes since the last release', '', generated.strip(), '']
    if sums.strip():
        out += ['## SHA256SUMS', '', '```', sums.strip(), '```', '']
    return '\n'.join(out)


# --- main -----------------------------------------------------------------

def write_outputs(path, outputs):
    if path:
        with open(path, 'a', encoding='utf-8') as f:
            for key in sorted(outputs):
                f.write('%s=%s\n' % (key, outputs[key]))


def write_summary(path, title, lines):
    if path:
        with open(path, 'a', encoding='utf-8') as f:
            f.write('### %s\n\n' % title)
            for line in lines:
                f.write('- %s\n' % line)
            f.write('\n')


def main(argv=None, api=gh_api, write=gh_write):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    sub = ap.add_subparsers(dest='command', required=True)
    repo_default = os.environ.get('GH_REPO') or os.environ.get('GITHUB_REPOSITORY')
    summary_default = os.environ.get('GITHUB_STEP_SUMMARY')
    output_default = os.environ.get('GITHUB_OUTPUT')
    c = sub.add_parser('cutoff', help='take main\'s commit for tonight')
    c.add_argument('--repo', default=repo_default)
    c.add_argument('--dry-run', action='store_true')
    c.add_argument('--if-due', action='store_true')
    c.add_argument('--output', default=output_default)
    c.add_argument('--summary', default=summary_default)
    d = sub.add_parser('due', help='whether the night\'s cutoff is still owed')
    d.add_argument('--repo', default=repo_default)
    d.add_argument('--output', default=output_default)
    d.add_argument('--summary', default=summary_default)
    p = sub.add_parser('plan', help='whether the night\'s builds are there')
    p.add_argument('--repo', default=repo_default)
    p.add_argument('--retry', action='store_true')
    p.add_argument('--output', default=output_default)
    p.add_argument('--summary', default=summary_default)
    a = sub.add_parser('assemble', help='check the packages and put them in one folder')
    a.add_argument('--artifacts', required=True)
    a.add_argument('--out', required=True)
    u = sub.add_parser('check-uploaded', help='hold the release\'s assets to the folder')
    u.add_argument('--dir', required=True)
    u.add_argument('--assets', required=True, help='name, size and state per line, tab separated')
    n = sub.add_parser('notes', help='write the nightly\'s notes')
    n.add_argument('--repo', default=repo_default)
    n.add_argument('--commit', required=True)
    n.add_argument('--cutoff', required=True)
    n.add_argument('--version', required=True)
    n.add_argument('--runs', required=True)
    n.add_argument('--server', default=os.environ.get('GITHUB_SERVER_URL', 'https://github.com'))
    n.add_argument('--generated')
    n.add_argument('--sums')
    n.add_argument('--out', required=True)
    r = sub.add_parser('retire', help='delete the older published nightlies, and their tags')
    r.add_argument('--repo', default=repo_default)
    r.add_argument('--keep', required=True)
    r.add_argument('--summary', default=summary_default)
    args = ap.parse_args(argv)
    if args.command in ('cutoff', 'due', 'plan', 'notes', 'retire') and not args.repo:
        ap.error('give --repo, or set GH_REPO or GITHUB_REPOSITORY')

    if args.command == 'cutoff':
        status, why = cutoff(args, api=api, write=write)
        write_outputs(args.output, {'taken': 'false' if getattr(args, 'taken', True) is False else 'true'})
        write_summary(args.summary, 'Nightly cutoff', why)
        return status
    if args.command == 'due':
        due, why = owed(api, args.repo, datetime.datetime.now(datetime.timezone.utc),
                        os.environ.get('GITHUB_RUN_ID'))
        for line in why:
            log(line)
        write_outputs(args.output, {'due': 'true' if due else 'false'})
        write_summary(args.summary, 'Nightly cutoff owed?', why)
        return 0
    if args.command == 'plan':
        outputs, why = plan(args, api=api, write=write)
        for line in why:
            log(line)
        write_outputs(args.output, outputs)
        write_summary(args.summary, 'Nightly builds', why)
        return 0
    if args.command == 'retire':
        status, why = retire(api, write, args.repo, args.keep)
        for line in why:
            log(line)
        write_summary(args.summary, 'Older nightlies', why)
        return status
    if args.command == 'assemble':
        problems = assemble(args.artifacts, args.out)
        for line in problems:
            log('::error::%s' % line)
        return 1 if problems else 0
    if args.command == 'check-uploaded':
        with open(args.assets, encoding='utf-8') as f:
            problems = check_uploaded(args.dir, f.read())
        for line in problems:
            log('::error::%s' % line)
        return 1 if problems else 0
    runs = dict(item.split('=', 1) for item in args.runs.split(',') if '=' in item)
    if set(runs) != set(p for p, _, _ in PLATFORMS):
        ap.error('--runs names %s' % ', '.join(p for p, _, _ in PLATFORMS))

    def text(path):
        if not path:
            return ''
        with open(path, encoding='utf-8') as f:
            return f.read()
    body = notes(args.commit, args.cutoff, args.version, runs, args.server, args.repo,
                 text(args.generated), text(args.sums))
    with open(args.out, 'w', encoding='utf-8', newline='\n') as f:
        f.write(body)
    return 0


if __name__ == '__main__':
    sys.exit(main())
