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
  and current versions of the third-party libraries (OpenSSL first).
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

## Building

Build scripts from OXT Lite 7 are at the top of the tree
(`build-win-x64.bat`, `build-linux-x64.sh`, `build-release.sh` for macOS,
and others per platform). They expect prebuilt third-party libraries that
are not in this repository; documented, one-step builds for each platform
are the first piece of OXTB7 work.

## Community

Questions and discussion: the [OpenXTalk forums](https://openxtalk.org/forum/).
Bug reports and pull requests are welcome here.

## Licence

OXTB7 is free software under the GNU General Public License version 3, with
the exception for OpenSSL and ATL that LiveCode Ltd granted; see
[LICENSE](LICENSE). Third-party libraries in `thirdparty/` keep their own
licences.
