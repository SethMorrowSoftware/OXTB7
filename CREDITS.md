# Credits

OXTB7 is a community effort. It stands on the work below.

## LiveCode Community 7.1.4

Copyright © 2003-2015 LiveCode Ltd (formerly Runtime Revolution Ltd),
Edinburgh, and the LiveCode contributors. Released under GPLv3 with an
exception for OpenSSL and ATL (see [LICENSE](LICENSE)). Source:
[github.com/livecode/livecode](https://github.com/livecode/livecode), tag
`7.1.4`, with [livecode-ide](https://github.com/livecode/livecode-ide) and
[livecode-thirdparty](https://github.com/livecode/livecode-thirdparty).

## OXT Lite 7

OXT Lite 7 (versioned 7.4.1) ported and modernised LiveCode Community
7.1.4. It is the tree OXTB7 starts from;
[NOTICE-OF-MODIFICATIONS.md](NOTICE-OF-MODIFICATIONS.md) says whose work
it is. It includes:

- 64-bit macOS on Intel and Apple Silicon, and builds for Linux x86, x64,
  ARM, ARM64 and RISC-V, Windows x86 and x64, Haiku and FreeBSD.
- The PowerPC Mac OS X 10.4 (Tiger) port, built in a Tiger virtual
  machine.
- Engine additions: `webDownload` and its messages, webtalk, ODT export,
  media export, Haiku audio, video, menus and dialogs, GLX on Linux.
- OpenSSL 1.1.1 support, the build and bootstrap scripts, the oxtspeak
  speech component, the stack decoder and the modernisation plans in
  `plans/`.

## OpenXTalk-Beyond

The Python 3 port of gyp and the Windows shell helper come from
[OpenXTalk-Beyond](https://github.com/SethMorrowSoftware/OpenXTalk-Beyond),
the OpenXTalk community's LiveCode 9 based IDE, and its contributors.

## Third-party libraries

The libraries in `thirdparty/` are the work of their own authors and keep
their own licences, which are in each library's folder.

The prebuilt OpenSSL, Curl and ICU libraries that builds download (see
[BUILDING.md](BUILDING.md)) are the work of the OpenSSL Project, Daniel
Stenberg and the Curl contributors, and the Unicode Consortium, under
their own licences.

## Keeping these credits

The OXTB7 contributors' own work carries one additional term under
section 7(b) of the GPLv3: whoever passes it on keeps these credits and
the credit to OXTB7 and its contributors in the About box. See
[ADDITIONAL-TERMS.md](ADDITIONAL-TERMS.md).
