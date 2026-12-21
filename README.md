# OXTB7

OXTB7 is a free, open source xTalk development environment built on the
LiveCode Community 7 engine. You build programs with an English-like
scripting language in the HyperCard/HyperTalk tradition ("xTalk"): you lay
out stacks of cards with buttons, fields and other controls, and write
scripts that respond to what the user does.

```
on mouseUp
   put "Hello, world!" into field "Greeting"
end mouseUp
```

OXTB7 stays on the 7 engine on purpose. It has no widgets and no LiveCode
Builder: the goal is a solid, fast, well-tested classic xTalk engine and
IDE that keeps running the stacks people already have.

## Status

OXTB7 is at the start of its work. This repository holds the source as it
was handed over; there is no OXTB7 release yet. The work ahead:

- Reproducible builds and continuous integration on Windows, macOS and
  Linux.
- A test suite, including a corpus of existing stacks that must keep
  opening and running exactly as before.
- Security and crash fixes, many of them carried over from
  [OXT-Beyond](https://github.com/SethMorrowSoftware/OpenXTalk-Beyond),
  and current versions of the third-party libraries (OpenSSL 3.5 and Curl 8
  since 7.4.2).
- Quality-of-life fixes in the IDE, and the OXTB7 branding.
- Installers and portable packages for each platform.

Compatibility comes first: a change that would alter what an existing
script or stack does is kept out, or made opt-in.

## Where OXTB7 comes from

- **LiveCode Community 7.1.4** (2015), the GPLv3 edition of LiveCode by
  LiveCode Ltd and its contributors. The first commit in this repository is
  that release, unmodified, from
  [github.com/livecode/livecode](https://github.com/livecode/livecode/tree/7.1.4)
  with its `ide` and `thirdparty` submodules in place.
- **OXT Lite 7** by Tom Perry, which carries 7.1.4 forward as version
  7.4.1: 64-bit and Apple Silicon macOS work, Linux on ARM and RISC-V,
  Haiku and FreeBSD ports, a PowerPC Mac OS X 10.4 port, `webDownload` and
  other engine additions. The second commit is his work.

See [CREDITS.md](CREDITS.md) and
[NOTICE-OF-MODIFICATIONS.md](NOTICE-OF-MODIFICATIONS.md).
LiveCode's own README for this source is kept at
[docs/history/README-LiveCode-7.md](docs/history/README-LiveCode-7.md).

## Downloads

The newest release for every platform is on
[OXTB7's site](https://sethmorrowsoftware.github.io/OXTB7/), and every
release on [the releases page](https://github.com/SethMorrowSoftware/OXTB7/releases).
The site is built by `tools/pages/build_pages.py`
(`.github/workflows/pages.yml`).

A nightly build of main, for trying fixes before they are released, is
published every night as a pre-release on
[the releases page](https://github.com/SethMorrowSoftware/OXTB7/releases?q=nightly&expanded=true)
(`.github/workflows/nightly.yml`, `tools/ci/nightly.py`). Each one replaces
the one before; Check for Updates and the site offer only releases.

## User Guide

Help > User Guide opens OXTB7's guide in the system's web browser: a first
stack, the IDE's windows, finding errors, standalones and keyboard
shortcuts. It is written in
[ide/Tools/Documentation/guide/user-guide.md](ide/Tools/Documentation/guide/user-guide.md),
which GitHub shows with its pictures, and `tools/user_guide.py` makes the
page beside it (`--check` says whether the page is up to date). Its
pictures come from the screenshot tour (`tools/ci/ui_tour.py`).

## Building

See [BUILDING.md](BUILDING.md): `tools/build-windows.ps1` on Windows and
`tools/build-linux.sh` on Linux fetch the prebuilt libraries and build every
engine and external. CI builds Windows and Linux on every pull request.

## Running on Linux

OXTB7 needs GTK 2 (`libgtk2.0-0` on Debian and Ubuntu). Started from a
terminal, it can print two messages that come from GTK 2 and change nothing
in OXTB7:

- `Unable to locate theme engine in module_path: "adwaita"`: the desktop's
  theme is Adwaita and GTK 2's engine for it is not installed (Debian and
  Ubuntu have it in `gnome-themes-extra`). Controls are then drawn in GTK
  2's plain look.
- `GLib-GObject-CRITICAL ... GtkSettings ... instance finalization` when it
  quits: GTK 2 tidying up as the engine closes its connection to the
  display, after every window has closed.

To see which system libraries the engine loads, and from where, start it
with `OXTB7_STUB_LOG=1` set.

## Community

Questions and discussion: the [OpenXTalk forums](https://openxtalk.org/forum/).
Bug reports and pull requests are welcome here.

## Licence

OXTB7 is free software under the GNU General Public License version 3, with
the exception for OpenSSL and ATL that LiveCode Ltd granted; see
[LICENSE](LICENSE). Third-party libraries in `thirdparty/` keep their own
licences.

The OXTB7 contributors' own work also carries one additional term under
section 7(b) of the GPLv3: whoever passes it on keeps its attribution
notices, and keeps the credit to OXTB7 and its contributors, with the
link to this repository, in the About box or whatever shows the
program's legal notices. It covers only their own work, not LiveCode
Ltd's, Tom Perry's or anyone else's code, and asks nothing of apps made
with OXTB7. See [ADDITIONAL-TERMS.md](ADDITIONAL-TERMS.md).
