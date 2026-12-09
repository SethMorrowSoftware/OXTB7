#!/bin/bash
###############################################################################
# build-freebsd-x86_64.sh
#
# Cross-compile the LiveCode Community 7.4.1 standalone engine for FreeBSD
# 14.2 x86_64 on a Linux host using clang-18.
#
# This script uses the FreeBSD sysroot in:
#   thirdparty/BSD/freebsd-sysroot/
#
# If the sysroot is not present, it runs fetch-freebsd-sysroot.sh to create it.
#
# The script does NOT interfere with other build processes:
#   - Uses separate build dir: build-freebsd-x86_64/
#   - Does not modify existing Linux builds
#   - Prebuilt libs (OpenSSL, curl, ICU) are reused from prebuilt/lib/linux/x86_64/
#
# Usage:
#   bash build-freebsd-x86_64.sh              # Release build (default)
#   bash build-freebsd-x86_64.sh debug        # Debug build
#
# Requirements:
#   - clang-18 (for FreeBSD cross-compilation target support)
#   - python2 (in thirdparty/python2/)
#   - The FreeBSD sysroot (auto-fetched if missing)
###############################################################################
set -eu

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

BUILDTYPE="${1:-Release}"
case "$(echo "$BUILDTYPE" | tr '[:upper:]' '[:lower:]')" in
    release) BUILDTYPE="Release" ;;
    debug)   BUILDTYPE="Debug" ;;
    *)
        echo "ERROR: Invalid build type '$BUILDTYPE'. Use 'Release' or 'Debug'."
        exit 1
        ;;
esac

# FreeBSD sysroot location (self-contained in the project)
SYSROOT="${SCRIPT_DIR}/thirdparty/BSD/freebsd-sysroot"

# Build output directory
BUILD_DIR="build-freebsd-x86_64/livecode"

# ---------------------------------------------------------------------------
# Pre-flight checks
# ---------------------------------------------------------------------------
echo "=== LiveCode FreeBSD x86_64 Cross-Build ==="
echo "  Build type: ${BUILDTYPE}"
echo "  Sysroot:    ${SYSROOT}"
echo ""

# Check clang-18
if ! command -v clang-18 &>/dev/null; then
    echo "ERROR: clang-18 is required for FreeBSD cross-compilation."
    echo "  Install with: sudo apt-get install -y clang-18"
    exit 1
fi

# Check python2
PYTHON2_DIR="${SCRIPT_DIR}/thirdparty/python2/install/bin"
if [ ! -x "${PYTHON2_DIR}/python2" ]; then
    echo "ERROR: python2 not found in thirdparty/python2/"
    exit 1
fi

# Check FreeBSD sysroot
if [ ! -d "${SYSROOT}/usr/include" ]; then
    echo "FreeBSD sysroot not found. Running fetch-freebsd-sysroot.sh..."
    bash "${SCRIPT_DIR}/prebuilt/fetch-freebsd-sysroot.sh"
    if [ ! -d "${SYSROOT}/usr/include" ]; then
        echo "ERROR: Failed to set up FreeBSD sysroot."
        exit 1
    fi
fi

# ---------------------------------------------------------------------------
# Set up cross-compilation environment
# ---------------------------------------------------------------------------
export PATH="${PYTHON2_DIR}:${PATH}"

export CC="clang-18"
export CXX="clang++-18"

FREEBSD_TARGET="x86_64-unknown-freebsd14"
export CFLAGS="--target=${FREEBSD_TARGET} --sysroot=${SYSROOT} -Wno-implicit-function-declaration -Wno-int-conversion"
export CXXFLAGS="--target=${FREEBSD_TARGET} --sysroot=${SYSROOT}"
# Use lld-18 because FreeBSD's libc has versioned symbols (e.g. iconv@FBSD_1.3)
# that the GNU linker cannot resolve.
export LDFLAGS="--target=${FREEBSD_TARGET} --sysroot=${SYSROOT} -L${SYSROOT}/usr/local/lib -fuse-ld=lld-18"

# ---------------------------------------------------------------------------
# Configure with GYP
# ---------------------------------------------------------------------------
echo "--- Configuring build system ---"
if [ ! -f "${BUILD_DIR}/Makefile" ]; then
    ./config.sh --platform freebsd-x86_64
fi

# ---------------------------------------------------------------------------
# Build the standalone engine
# ---------------------------------------------------------------------------
echo "--- Building standalone engine (${BUILDTYPE}) ---"
make -C "${BUILD_DIR}" BUILDTYPE="${BUILDTYPE}" standalone -j$(nproc)

# ---------------------------------------------------------------------------
# Locate and verify the output
# ---------------------------------------------------------------------------
STANDALONE="${BUILD_DIR}/out/${BUILDTYPE}/standalone-community"

echo ""
echo "=== Build complete ==="
if [ -f "${STANDALONE}" ]; then
    echo "  Output: ${STANDALONE}"
    file "${STANDALONE}"
    echo ""
    echo "  To deploy as a runtime:"
    echo "    mkdir -p ide/Tools/Runtime/FreeBSD/x86-64"
    echo "    cp ${STANDALONE} ide/Tools/Runtime/FreeBSD/x86-64/Standalone"
else
    echo "  WARNING: standalone-community not found at expected location"
    echo "  Check ${BUILD_DIR}/out/${BUILDTYPE}/ for build artifacts"
    exit 1
fi
