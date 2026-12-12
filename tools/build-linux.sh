#!/bin/bash
# Builds the OXTB7 engines and externals for Linux.
#
# The same steps run on a developer's machine and in CI
# (.github/workflows/build-linux.yml):
#
#   1. fetch the prebuilt OpenSSL, Curl and ICU libraries (tools/prebuilts.py)
#   2. generate the makefiles with gyp (Python 3), through config.sh
#   3. build them with make
#
# The engines and externals land in linux-<arch>-bin/ at the top of the tree;
# tools/package.py makes the IDE folder you run from them.
#
# Usage: tools/build-linux.sh [--arch x86_64|x86|arm64|arm|riscv64]
#                             [--debug] [--jobs N] [--skip-fetch] [targets...]
# With no targets, everything is built ("all").
#
# Packages needed on Debian or Ubuntu:
#   build-essential python3 perl bison flex pkg-config
#   libx11-dev libxext-dev libxrender-dev libxft-dev libxinerama-dev libxv-dev
#   libxcursor-dev libfreetype6-dev libfontconfig1-dev libexpat1-dev
#   libgtk2.0-dev libpopt-dev libgl-dev libglu1-mesa-dev

set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ARCH="$(uname -m)"
case "$ARCH" in
    i?86) ARCH=x86 ;;
    aarch64) ARCH=arm64 ;;
    armv*) ARCH=arm ;;
esac
BUILDTYPE=Release
JOBS="$(nproc 2>/dev/null || echo 2)"
FETCH=1
TARGETS=()

while [ $# -gt 0 ]; do
    case "$1" in
        --arch) ARCH="$2"; shift 2 ;;
        --debug) BUILDTYPE=Debug; shift ;;
        --jobs) JOBS="$2"; shift 2 ;;
        --skip-fetch) FETCH=0; shift ;;
        -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
        -*) echo "unknown option: $1" >&2; exit 2 ;;
        *) TARGETS+=("$1"); shift ;;
    esac
done
[ ${#TARGETS[@]} -gt 0 ] || TARGETS=(all)

# 32-bit x86 on a 64-bit x86 machine: build with -m32 against the i386
# libraries (Debian/Ubuntu: dpkg --add-architecture i386, gcc-multilib,
# g++-multilib and the packages above with :i386).
if [ "$ARCH" = x86 ] && [ "$(uname -m)" = x86_64 ]; then
    export CC="${CC:-gcc -m32}" CXX="${CXX:-g++ -m32}" LINK="${LINK:-g++ -m32}"
    export PKG_CONFIG_LIBDIR="${PKG_CONFIG_LIBDIR:-/usr/lib/i386-linux-gnu/pkgconfig:/usr/share/pkgconfig}"
fi

echo "== OXTB7 Linux build: $ARCH $BUILDTYPE, $JOBS jobs"

if [ "$FETCH" = 1 ]; then
    echo "== Fetching prebuilt libraries"
    python3 tools/prebuilts.py fetch "linux-$ARCH"
fi

echo "== Generating makefiles"
./config.sh --platform "linux-$ARCH"

echo "== Building ${TARGETS[*]}"
make -C "build-linux-$ARCH/livecode" BUILDTYPE="$BUILDTYPE" -j"$JOBS" "${TARGETS[@]}"

echo "== Done: linux-$ARCH-bin"
ls -1 "linux-$ARCH-bin" | sed 's/^/   /'
