# Contributing to OXTB7

Bug reports, fixes and tests are welcome. Questions and discussion are on
the [OpenXTalk forums](https://openxtalk.org/forum/).

## The first rule: old stacks keep working

OXTB7 exists to keep running the stacks people already have. A change
must not alter what an existing script or stack does. If a fix cannot
avoid that, keep the old behaviour and make the new one something a
script asks for, and say so in the pull request. Each release's notes
list, under Compatibility, anything a stack could see differently
([CHANGELOG.md](CHANGELOG.md)).

OXTB7 stays on the LiveCode 7 engine on purpose: no widgets and no
LiveCode Builder. New language features belong in
[OXT-Beyond](https://github.com/SethMorrowSoftware/OpenXTalk-Beyond).

## Reporting a bug

Open an [issue](https://github.com/SethMorrowSoftware/OXTB7/issues), or
post on the forum's OXTB7 board. Say which version and build (Help >
About OXTB7), which download and operating system, what you did, what
happened and what you expected. A small stack or script that shows the
problem is the quickest way to a fix. For a security problem, see
[SECURITY.md](SECURITY.md).

## Building

[BUILDING.md](BUILDING.md) has one script for each platform; CI runs the
same scripts.

## Making a change

- **Every change comes with a test** that fails without it:
  - the engine: a test in `tests/lcs` (LiveCode 7's own script tests,
    run by `tools/ci/lcs_tests.py`), or in `tests/smoke` for files that
    must be refused;
  - the IDE: a test in `tests/ide`, run with the IDE engine and no
    window (`tools/ci/ide_checks.py <package>`), and for how a window
    looks, a step of the screenshot tour (`tools/ci/ui_tour.py`);
  - the build and release tools: a unit test in `tests/tools`
    (`python3 -m unittest discover -s tests/tools`).
- **The IDE's stacks are binary files.** A script in one is changed by
  `tools/ide_fixes/fix_stacks.py` or `tools/branding/patch_stacks.py`,
  which replace a handler with one of the same length (or several of one
  script with as many that are as long together), so that a review reads
  the old and the new handler as text and nothing else in the file moves.
  The IDE's own libraries (`ide/Tools/Toolset/libraries/*.livecodescript`)
  are text.
- After changing any file under `ide/Tools/Toolset`, run
  `python3 tools/update_baseline.py`: the updater's record of the
  Toolset must match it.
- **Look at it in a dark desktop too.** The screenshot tour pictures
  every IDE window light and dark; a finding it does not know fails the
  build. Fix the finding rather than add it to
  `tools/ci/ui-tour-baseline.txt`.
- Words that users read are plain and short, and say OXTB7.
- A workflow gives each job only the permissions it uses.

## Pull requests

One change, or a few closely related ones, in each pull request. Say what
changed and why, and what you ran. CI builds every platform and runs the
tests; a pull request is merged when it is green.

By contributing you agree that your work is under the project's licence,
GPLv3 with the additional term in
[ADDITIONAL-TERMS.md](ADDITIONAL-TERMS.md). There is no contributor
agreement to sign. LiveCode Ltd's contributing notes for the 7.1.4
source are kept, as history, in
[docs/history/HACKING.md](docs/history/HACKING.md).
