# Building OXTB7

Each platform has one script that fetches the prebuilt libraries, generates
the project files with gyp and builds everything. CI runs the same scripts.

## Windows

Needs Visual Studio 2022 or its Build Tools with the "Desktop development
with C++" workload and the C++ ATL component (for revBrowser), Python 3.8 or
later, and Git for Windows (its Perl and bash run some build steps).

```powershell
tools\build-windows.ps1                 # x64, Release
tools\build-windows.ps1 -Arch x86       # 32-bit
tools\build-windows.ps1 -Jobs 4 -LowPriority
```

The engines and externals end up in `win-x64-bin\` (and
`_build\win-x64\Release\`). The IDE engine is `oxtl7.exe`.

## Linux

On Debian or Ubuntu:

```sh
sudo apt-get install build-essential python3 perl bison flex pkg-config \
  libx11-dev libxext-dev libxrender-dev libxft-dev libxinerama-dev libxv-dev \
  libxcursor-dev libfreetype6-dev libfontconfig1-dev libexpat1-dev \
  libgtk2.0-dev libpopt-dev libgl-dev libglu1-mesa-dev
tools/build-linux.sh                    # this machine's architecture
tools/build-linux.sh --arch arm64 --jobs 4
```

32-bit x86 builds on a 64-bit x86 machine with `-m32`, which the script sets
for you, against Ubuntu's i386 libraries:

```sh
sudo dpkg --add-architecture i386 && sudo apt-get update
sudo apt-get -o Dpkg::Options::=--force-overwrite install gcc-multilib g++-multilib \
  libx11-dev:i386 libxext-dev:i386 libxrender-dev:i386 libxft-dev:i386 \
  libxinerama-dev:i386 libxv-dev:i386 libxcursor-dev:i386 libfreetype6-dev:i386 \
  libfontconfig1-dev:i386 libexpat1-dev:i386 libgtk2.0-dev:i386 libpopt-dev:i386 \
  libgl-dev:i386 libglu1-mesa-dev:i386
tools/build-linux.sh --arch x86
```

(`--force-overwrite` because Ubuntu 24.04's i386 and amd64 pango packages
ship different copies of one shared `.gir` file.)

32-bit ARM (armv7, hard float) cross-compiles on a 64-bit x86 machine with
the `arm-linux-gnueabihf` toolchain, which the script sets up for you: add
the `armhf` architecture (on Ubuntu its packages come from
`ports.ubuntu.com`), install `gcc-arm-linux-gnueabihf`,
`g++-arm-linux-gnueabihf` and the same libraries with `:armhf`, then run
`tools/build-linux.sh --arch arm`. With `qemu-user-static` the ARM engines
also run on that machine, which is how CI tests them.

The engines and externals end up in `linux-<arch>-bin/`.

## Running the IDE

The engines cannot run the IDE from the build folder: the IDE (`ide/Tools`)
has to sit beside them. Make the portable folder, the same layout LiveCode 7's
installer made, and start the IDE engine in it:

```sh
python3 tools/package.py linux-x86_64-bin    # -> OXTB7-linux-x86_64/
OXTB7-linux-x86_64/oxtl7
python3 tools/package.py mac-bin             # -> OXTB7-mac/oxtl7.app
open OXTB7-mac/oxtl7.app
```

```powershell
python tools\package.py win-x64-bin         # -> OXTB7-win-x64\
OXTB7-win-x64\oxtl7.exe
```

CI makes the same folders and keeps them, packed (`OXTB7-linux-<arch>.tar.gz`,
`OXTB7-windows-<arch>.zip`, `OXTB7-mac.zip`), as the `OXTB7-linux-<arch>`,
`OXTB7-windows-<arch>` and `OXTB7-mac` artifacts of each build, ready to
download and run.

## Making a release

Push a tag (`git tag v<version> && git push origin v<version>`), or run the
Release workflow from the Actions tab with the tag. It builds and tests every
platform with the same workflows as CI, then makes a draft GitHub release
with each platform's IDE and a `SHA256SUMS.txt`. Read the draft and publish
it by hand.

## macOS

Needs Xcode (or its command line tools with a macOS SDK) and Python 3.

```sh
tools/build-mac.sh                      # universal: x86_64 and arm64
tools/build-mac.sh --arch arm64
```

The engines and externals end up in `mac-bin/` (and `_build/mac/Release/`),
for macOS 10.15 and later (11.0 for arm64). The binaries are not signed;
`tools/package.py mac-bin` puts the IDE into `OXTB7-mac/oxtl7.app`.

## Haiku, FreeBSD, PowerPC Tiger

OXT Lite 7's scripts are still the way to build these
(`build-haiku-x86_64.sh`, `build-freebsd-x86_64.sh`, and `tools/ppc/` on
the `ppc-tiger-snapshot` branch). They will move to the same one-script
form.

## Prebuilt libraries

LiveCode's server for the prebuilt OpenSSL, Curl and ICU libraries is gone.
OXTB7 keeps them as assets of a GitHub release of this repository, named
with their checksums in `prebuilt/versions/oxtb7`.
`python3 tools/prebuilts.py fetch <platform>` downloads, checks and unpacks
them into `prebuilt/` (the build scripts do this for you;
`python3 tools/prebuilts.py list` names the platforms). With `GH_TOKEN` set
(for example `GH_TOKEN=$(gh auth token)`) the download goes through the
GitHub API; CI passes its own token.

The current set, `prebuilts-2`, has OpenSSL 3.5 and Curl 8 built from their
official sources (pinned by SHA-256 in `prebuilt/versions/sources`) by
`tools/build_prebuilts.py`, which the **Prebuilt libraries** workflow runs
for every desktop platform; run it by hand with a release name to publish a
new set. ICU, and the Haiku, FreeBSD and RISC-V libraries, are still the ones
OXT Lite 7 was built with. The OpenSSL headers are in
`thirdparty/libopenssl/include/openssl`, with one `configuration-*.h` per
platform chosen by `configuration.h`.

The engine loads OpenSSL 3's legacy provider as well as the default one, so
the old ciphers (Blowfish, DES, RC2, RC4, CAST5) still encrypt and decrypt
as before. `tests/smoke/crypto-compat.lc` holds the output OpenSSL 1.1.1
gave and CI checks it on every platform.

## Checking a build

```sh
python3 tools/ci/check_build_output.py linux-x86_64-bin --server-test
```

checks that every engine and external was built and runs
`tests/smoke/server-smoke.lc` with the server engine.

```sh
xvfb-run -a python3 tools/ci/ide_smoke.py OXTB7-linux-x86_64 linux-x86_64-bin
```

starts the packaged IDE with a small stack that reports the engine version
and the externals the IDE loaded, then quits; it fails if the IDE cannot find
its Toolset or leaves out an external. (Drop `xvfb-run -a` on a desktop.)
