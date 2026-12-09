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
  libgtk2.0-dev libpopt-dev
tools/build-linux.sh                    # this machine's architecture
tools/build-linux.sh --arch arm64 --jobs 4
```

The engines and externals end up in `linux-<arch>-bin/`.

## macOS, Haiku, FreeBSD, PowerPC Tiger

OXT Lite 7's scripts are still the way to build these (`build-release.sh`
for macOS, `build-haiku-x86_64.sh`, `build-freebsd-x86_64.sh`, and
`tools/ppc/` on the `ppc-tiger-snapshot` branch). They will move to the
same one-script form.

## Prebuilt libraries

LiveCode's server for the prebuilt OpenSSL, Curl and ICU libraries is gone.
OXTB7 keeps them as assets of a GitHub release of this repository, named
with their checksums in `prebuilt/versions/oxtb7`.
`python3 tools/prebuilts.py fetch <platform>` downloads, checks and unpacks
them into `prebuilt/` (the build scripts do this for you;
`python3 tools/prebuilts.py list` names the platforms).

The current set is the one OXT Lite 7 was built with. Replacing it with
libraries built from current sources (OpenSSL 3, Curl 8) is the next
security step.

## Checking a build

```sh
python3 tools/ci/check_build_output.py linux-x86_64-bin --server-test
```

checks that every engine and external was built and runs
`tests/smoke/server-smoke.lc` with the server engine.
