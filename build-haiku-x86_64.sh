#!/bin/bash
###############################################################################
# build-haiku-x86_64.sh
#
# Cross-compile the LiveCode Community 7.4.1 standalone engine for Haiku
# x86_64 on an x86_64 Linux host.
#
# This script:
#   1. Builds prebuilt libraries (ICU 58.2, OpenSSL 1.1.1w, curl 7.88.1)
#      from source for Haiku x86_64 using the Haiku cross-compiler.
#   2. Configures GYP with --platform haiku-x86_64.
#   3. Cross-compiles the standalone engine.
#   4. Copies the output to the Runtime directory.
#
# This script does NOT interfere with other build processes:
#   - Uses separate build dir: _build/haiku-x86_64/livecode
#   - Prebuilt libs go to prebuilt/lib/haiku/x86_64/
#   - Does not modify existing x86/x64/arm/riscv builds
#
# Requirements:
#   - Haiku cross-compiler at prebuilt/haiku-additional-support/haiku-cross/cross-tools-x86_64
#   - Haiku sysroot at prebuilt/haiku-additional-support/haiku-cross/sysroot
#   - python2 (in thirdparty/python2/)
#   - perl
#   - make
#
# Usage:
#   bash build-haiku-x86_64.sh              # Release build (default)
#   bash build-haiku-x86_64.sh debug        # Debug build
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

# Haiku cross-compiler settings
# (toolchain rebuilt locally: prebuilt buildtools btrev43227 [gcc 13.3.0]
#  + sysroot pulled from the running Haiku VM's /boot/system/develop)
HAIKU_CROSS_DIR="${HAIKU_CROSS_DIR:-${SCRIPT_DIR}/prebuilt/haiku-additional-support/haiku-cross}"
CROSS_PREFIX="${HAIKU_CROSS_DIR}/cross-tools-x86_64/bin/x86_64-unknown-haiku"
CROSS_CC="${CROSS_PREFIX}-gcc"
CROSS_CXX="${CROSS_PREFIX}-g++"
CROSS_AR="${CROSS_PREFIX}-ar"
CROSS_RANLIB="${CROSS_PREFIX}-ranlib"
CROSS_STRIP="${CROSS_PREFIX}-strip"
CROSS_OBJCOPY="${CROSS_PREFIX}-objcopy"

# Haiku sysroot
SYSROOT="${HAIKU_CROSS_DIR}/sysroot"
# config/haiku.gypi reads this for its baked-in include/sysroot paths
export HAIKU_SYSROOT="${SYSROOT}"

# Prebuilt library versions (must match other platforms)
ICU_VERSION="58.2"
ICU_VERSION_MAJOR="58"
OPENSSL_VERSION="1.1.1w"
CURL_VERSION="7.88.1"

# Directories
PREBUILT_DIR="${SCRIPT_DIR}/prebuilt/lib/haiku/x86_64"
BUILD_PREBUILT_DIR="${SCRIPT_DIR}/prebuilt/build-haiku"
INSTALL_DIR="${BUILD_PREBUILT_DIR}/install"
BUILD_DIR="_build/haiku-x86_64/livecode"
RUNTIME_DIR="ide/Tools/Runtime/Haiku/x86_64"

# Haiku-specific include paths from the sysroot
HAIKU_INCLUDES="-I${SYSROOT}/develop/headers \
    -I${SYSROOT}/develop/headers/posix \
    -I${SYSROOT}/develop/headers/os \
    -I${SYSROOT}/develop/headers/config \
    -I${SYSROOT}/develop/headers/glibc \
    -I${SYSROOT}/develop/headers/bsd \
    -I${SYSROOT}/develop/headers/haiku-compat"

# Haiku-specific library paths from the sysroot
# Also include the cross-compiler's lib directory for libstdc++ and libgcc
HAIKU_LIBPATHS="-L${SYSROOT}/develop/lib \
    -L${SYSROOT}/boot/system/develop/lib \
    -L${HAIKU_CROSS_DIR}/cross-tools-x86_64/x86_64-unknown-haiku/lib \
    -L${HAIKU_CROSS_DIR}/cross-tools-x86_64/lib/gcc/x86_64-unknown-haiku/13.3.0"

# ---------------------------------------------------------------------------
# Helper functions
# ---------------------------------------------------------------------------
log() { echo ""; echo "=== $1 ==="; echo ""; }

check_tool() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "ERROR: Required tool '$1' not found in PATH."
        exit 1
    fi
}

# ---------------------------------------------------------------------------
# Pre-flight checks
# ---------------------------------------------------------------------------
log "PRE-FLIGHT CHECKS"

if [ ! -x "${CROSS_CC}" ]; then
    echo "ERROR: Haiku cross-compiler not found at ${CROSS_CC}"
    echo "  Download from: https://github.com/haiku/haiku-toolchains-ubuntu"
    exit 1
fi

if [ ! -d "${SYSROOT}/develop/headers" ]; then
    echo "ERROR: Haiku sysroot not found at ${SYSROOT}"
    echo "  Extract haiku.hpkg and haiku_devel.hpkg into ${SYSROOT}"
    exit 1
fi

check_tool python
check_tool make
check_tool perl

echo "Cross-CC:  ${CROSS_CC} ($(${CROSS_CC} -dumpversion 2>/dev/null || echo 'unknown'))"
echo "Cross-CXX: ${CROSS_CXX} ($(${CROSS_CXX} -dumpversion 2>/dev/null || echo 'unknown'))"
echo "Python:    $(python --version 2>&1)"
echo "Make:      $(make --version 2>&1 | head -1)"
echo "Perl:      $(perl -e 'print $];' 2>/dev/null)"
echo "Host:      $(uname -m)"
echo "Target:    Haiku x86_64"
echo "Build:     ${BUILDTYPE}"
echo "Sysroot:   ${SYSROOT}"
echo ""

# Verify the sysroot has essential libraries
if [ ! -f "${SYSROOT}/develop/lib/libroot.so" ]; then
    echo "ERROR: Haiku sysroot missing libroot.so"
    exit 1
fi
echo "Sysroot:   ${SYSROOT} (OK)"
echo ""

# ICU 67 headers require C++11
export CXX_STD=gnu++11

# ---------------------------------------------------------------------------
# Set up Python 2 (GYP requires Python 2)
# ---------------------------------------------------------------------------
PYTHON2_DIR="${SCRIPT_DIR}/thirdparty/python2/install/bin"
if [ -x "${PYTHON2_DIR}/python2" ]; then
    export PATH="${PYTHON2_DIR}:${PATH}"
    echo "Using bundled Python 2: $(python2 --version 2>&1)"
else
    if ! command -v python2 >/dev/null 2>&1; then
        echo "ERROR: Python 2 not found. Expected at ${PYTHON2_DIR}/python2"
        exit 1
    fi
    echo "Using system Python 2: $(python2 --version 2>&1)"
fi

# ---------------------------------------------------------------------------
# Fix execute permissions
# ---------------------------------------------------------------------------
log "FIXING EXECUTE PERMISSIONS"

chmod +x config.sh 2>/dev/null || true
chmod +x gyp/gyp 2>/dev/null || true
chmod +x fetch-libraries.sh 2>/dev/null || true
chmod +x prebuilt/fetch-libraries.sh 2>/dev/null || true
chmod +x tools/extract-debug-symbols.sh 2>/dev/null || true
find tools -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
find gyp -name "*.py" -exec chmod +x {} \; 2>/dev/null || true
if [ -d "${SCRIPT_DIR}/thirdparty/python2/install/bin" ]; then
    find "${SCRIPT_DIR}/thirdparty/python2/install/bin" -type f -exec chmod +x {} \; 2>/dev/null || true
fi

# ---------------------------------------------------------------------------
# Build prebuilt libraries from source for Haiku x86_64
# ---------------------------------------------------------------------------
log "SETTING UP PREBUILT LIBRARIES FOR Haiku x86_64"

NEEDS_BUILD=0
if [ ! -d "${PREBUILT_DIR}" ]; then
    NEEDS_BUILD=1
else
    for lib in libcustomcrypto.a libcustomssl.a libcurl.a libicudata.a libicui18n.a libicuuc.a; do
        if [ ! -f "${PREBUILT_DIR}/${lib}" ]; then
            NEEDS_BUILD=1
            break
        fi
    done
fi

if [ "${NEEDS_BUILD}" -eq 1 ]; then
    echo "Building prebuilt libraries from source for Haiku x86_64..."

    mkdir -p "${BUILD_PREBUILT_DIR}"
    mkdir -p "${INSTALL_DIR}"
    mkdir -p "${PREBUILT_DIR}"

    # Cross-compilation flags for prebuilt libs
    export CC="${CROSS_CC}"
    export CXX="${CROSS_CXX}"
    export AR="${CROSS_AR}"
    export RANLIB="${CROSS_RANLIB}"
    export CFLAGS="-fPIC -O2 ${HAIKU_INCLUDES}"
    export CXXFLAGS="-fPIC -O2 ${HAIKU_INCLUDES}"
    export LDFLAGS="${HAIKU_LIBPATHS} -lroot"

    # -----------------------------------------------------------------------
    # ICU 58.2
    # -----------------------------------------------------------------------
    echo ""
    echo "--- Building ICU ${ICU_VERSION} for Haiku x86_64 ---"

    cd "${BUILD_PREBUILT_DIR}"

    ICU_TGZ="icu4c-${ICU_VERSION//./_}-src.tgz"
    ICU_SRC="icu"
    ICU_ARCH_SRC="icu-${ICU_VERSION}-haiku"

    if [ ! -f "${ICU_TGZ}" ]; then
        echo "Fetching ICU source..."
        curl --fail -L "https://github.com/unicode-org/icu/releases/download/release-58-2/icu4c-58_2-src.tgz" -o "${ICU_TGZ}"
    fi

    if [ ! -d "${ICU_SRC}" ]; then
        echo "Unpacking ICU source..."
        tar -xf "${ICU_TGZ}"
        mv icu "${ICU_SRC}" 2>/dev/null || true
    fi

    if [ ! -d "${ICU_ARCH_SRC}" ]; then
        cp -r "${ICU_SRC}" "${ICU_ARCH_SRC}"
    fi

    cd "${ICU_ARCH_SRC}"

    # Fix xlocale.h missing on modern systems
    sed -i 's/#   include <xlocale.h>/#   include <locale.h>/' source/i18n/digitlst.cpp 2>/dev/null || true

    ICU_CONFIG="--disable-shared --enable-static --prefix=${INSTALL_DIR}/icu \
        --with-data-packaging=archive --disable-samples --disable-tests --disable-extras"

    echo "Configuring ICU for Haiku x86_64..."
    # ICU cross-compile: build a native version first for tools, then cross-compile
    # Stage 1: native build (for tools like icupkg)
    if [ ! -f "${BUILD_PREBUILT_DIR}/icu-${ICU_VERSION}-native/source/configure" ]; then
        cp -r "${BUILD_PREBUILT_DIR}/${ICU_SRC}" "${BUILD_PREBUILT_DIR}/icu-${ICU_VERSION}-native"
    fi
    # Fix xlocale.h missing on modern Linux (apply to native copy too)
    sed -i 's/#   include <xlocale.h>/#   include <locale.h>/' "${BUILD_PREBUILT_DIR}/icu-${ICU_VERSION}-native/source/i18n/digitlst.cpp" 2>/dev/null || true
    if [ ! -f "${BUILD_PREBUILT_DIR}/icu-native-built.marker" ]; then
        echo "  Stage 1: Building native ICU tools..."
        cd "${BUILD_PREBUILT_DIR}/icu-${ICU_VERSION}-native"
        # Save cross-compiler env, use native compiler
        unset CC CXX AR RANLIB LDFLAGS
        export CC="gcc"
        export CXX="g++"
        export CFLAGS=""
        export CXXFLAGS=""
        export LDFLAGS=""
        ./source/runConfigureICU Linux --prefix="${BUILD_PREBUILT_DIR}/icu-native-install" \
            --disable-samples --disable-tests --disable-extras --with-data-packaging=archive
        make -j$(nproc)
        make install
        touch "${BUILD_PREBUILT_DIR}/icu-native-built.marker"
        # Restore cross-compiler env
        export CC="${CROSS_CC}"
        export CXX="${CROSS_CXX}"
        export AR="${CROSS_AR}"
        export RANLIB="${CROSS_RANLIB}"
        export CFLAGS="-fPIC -O2 ${HAIKU_INCLUDES}"
        export CXXFLAGS="-fPIC -O2 ${HAIKU_INCLUDES}"
        export LDFLAGS="${HAIKU_LIBPATHS} -lroot"
    fi

    # Stage 2: cross-compile for Haiku x86_64
    echo "  Stage 2: Cross-compiling ICU for Haiku x86_64..."
    cd "${BUILD_PREBUILT_DIR}/${ICU_ARCH_SRC}"
    # Update config.sub and config.guess for Haiku target recognition
    cp /usr/share/misc/config.sub ./source/config.sub 2>/dev/null || true
    cp /usr/share/misc/config.guess ./source/config.guess 2>/dev/null || true

    # When cross-compiling, configure cannot run test executables.
    # Cache the results of runtime tests so configure doesn't fail.
    cat > config.cache <<'CACHEEOF'
ac_cv_namespace_ok=yes
ac_cv_override_cxx_allocation_ok=yes
ac_cv_override_placement_new_ok=yes
ac_cv_run_pthread_test=yes
ac_cv_pthread_ok=yes
CACHEEOF

    ./source/configure --host=x86_64-unknown-haiku ${ICU_CONFIG} \
        --with-cross-build="${BUILD_PREBUILT_DIR}/icu-${ICU_VERSION}-native" \
        --cache-file=config.cache

    # Disable C++11 flag that may cause issues
    sed -i -e "s/\(^CXXFLAGS.*\)--std=c++0x/\1/" icudefs.mk 2>/dev/null || true

    echo "Building ICU..."
    make -j$(nproc)
    make install

    cd "${BUILD_PREBUILT_DIR}"

    # Copy ICU libraries to output
    echo "Copying ICU libraries to ${PREBUILT_DIR}/"
    for lib in libicudata libicui18n libicuio libicutu libicuuc; do
        # Static ICU libs may have 's' prefix (libsicudata.a instead of libicudata.a)
        if [ -f "${INSTALL_DIR}/icu/lib/${lib}.a" ]; then
            cp "${INSTALL_DIR}/icu/lib/${lib}.a" "${PREBUILT_DIR}/"
            echo "  Copied: ${lib}.a"
        elif [ -f "${INSTALL_DIR}/icu/lib/libs${lib#lib}.a" ]; then
            cp "${INSTALL_DIR}/icu/lib/libs${lib#lib}.a" "${PREBUILT_DIR}/${lib}.a"
            echo "  Copied: ${lib}.a (from libs${lib#lib}.a)"
        else
            echo "  WARNING: ${lib}.a not found!"
        fi
    done

    # Create dummy stubs for libicule and libiculx (layout engine not built)
    echo 'static int dummy_icu_layout;' | ${CROSS_CC} -x c - -c -o "${BUILD_PREBUILT_DIR}/dummy_layout.o" 2>/dev/null
    for stublib in libicule libiculx; do
        ${CROSS_AR} rcs "${PREBUILT_DIR}/${stublib}.a" "${BUILD_PREBUILT_DIR}/dummy_layout.o"
        echo "  Created stub: ${stublib}.a"
    done

    # -----------------------------------------------------------------------
    # OpenSSL 1.1.1w
    # -----------------------------------------------------------------------
    echo ""
    echo "--- Building OpenSSL ${OPENSSL_VERSION} for Haiku x86_64 ---"

    cd "${BUILD_PREBUILT_DIR}"

    OPENSSL_TGZ="openssl-${OPENSSL_VERSION}.tar.gz"
    OPENSSL_SRC="openssl-${OPENSSL_VERSION}"

    if [ ! -f "${OPENSSL_TGZ}" ]; then
        echo "Fetching OpenSSL source..."
        curl --fail -L "https://github.com/openssl/openssl/releases/download/OpenSSL_1_1_1w/openssl-${OPENSSL_VERSION}.tar.gz" -o "${OPENSSL_TGZ}"
    fi

    if [ ! -d "${OPENSSL_SRC}" ]; then
        echo "Unpacking OpenSSL source..."
        tar -xf "${OPENSSL_TGZ}"
    fi

    cd "${OPENSSL_SRC}"

    echo "Configuring OpenSSL for Haiku x86_64..."
    # Use BSD-x86_64 configuration for Haiku (Haiku is BeOS-derived, POSIX-compatible)
    # Disable devcrypto engine (Haiku doesn't have crypto/cryptodev.h)
    ./Configure BSD-x86_64 \
        no-shared no-hw no-idea no-rc5 no-ssl3 no-comp no-engine \
        --prefix="${INSTALL_DIR}/openssl" \
        --openssldir="${INSTALL_DIR}/openssl/ssl" \
        -fPIC \
        CC="${CROSS_CC}" AR="${CROSS_AR}" RANLIB="${CROSS_RANLIB}"

    echo "Building OpenSSL..."
    # Build only the libraries, not the tests (tests fail to link due to Haiku's
    # socket functions being in libnetwork, not libc)
    make -j$(nproc) build_libs
    # Install manually since 'make install_sw' may also try to build tests
    mkdir -p "${INSTALL_DIR}/openssl/lib"
    cp libssl.a libcrypto.a "${INSTALL_DIR}/openssl/lib/"
    mkdir -p "${INSTALL_DIR}/openssl/include"
    cp -r include/openssl "${INSTALL_DIR}/openssl/include/"

    cd "${BUILD_PREBUILT_DIR}"

    # Copy OpenSSL libraries to output
    echo "Copying OpenSSL libraries to ${PREBUILT_DIR}/"
    for lib in libssl libcrypto; do
        cp "${INSTALL_DIR}/openssl/lib/${lib}.a" "${PREBUILT_DIR}/"
        echo "  Copied: ${lib}.a"
    done

    # Rename to match what the project expects
    cp "${PREBUILT_DIR}/libcrypto.a" "${PREBUILT_DIR}/libcustomcrypto.a"
    cp "${PREBUILT_DIR}/libssl.a" "${PREBUILT_DIR}/libcustomssl.a"
    echo "  Copied: libcustomcrypto.a"
    echo "  Copied: libcustomssl.a"

    # -----------------------------------------------------------------------
    # curl 7.88.1
    # -----------------------------------------------------------------------
    echo ""
    echo "--- Building curl ${CURL_VERSION} for Haiku x86_64 ---"

    cd "${BUILD_PREBUILT_DIR}"

    CURL_TGZ="curl-${CURL_VERSION}.tar.gz"
    CURL_SRC="curl-${CURL_VERSION}"

    if [ ! -f "${CURL_TGZ}" ]; then
        echo "Fetching curl source..."
        curl --fail -L "https://curl.se/download/curl-${CURL_VERSION}.tar.gz" -o "${CURL_TGZ}"
    fi

    if [ ! -d "${CURL_SRC}" ]; then
        echo "Unpacking curl source..."
        tar -xf "${CURL_TGZ}"
    fi

    cd "${CURL_SRC}"

    echo "Configuring curl for Haiku x86_64..."
    # Create a compatibility ifaddrs.h wrapper (Haiku has it in bsd/ifaddrs.h)
    mkdir -p lib/haiku-compat
    cat > lib/haiku-compat/ifaddrs.h << 'IFADDRS_EOF'
#ifndef _HAIKU_IFADDRS_COMPAT_H
#define _HAIKU_IFADDRS_COMPAT_H
#include <bsd/ifaddrs.h>
#endif
IFADDRS_EOF

    CFLAGS="${CFLAGS} -DHAVE_IFADDRS_H -D_DEFAULT_SOURCE -I${PWD}/lib/haiku-compat" \
    CPPFLAGS="-I${SYSROOT}/develop/headers -I${SYSROOT}/develop/headers/posix -I${SYSROOT}/develop/headers/os -I${SYSROOT}/develop/headers/config -I${SYSROOT}/develop/headers/glibc -I${SYSROOT}/develop/headers/bsd -I${PWD}/lib/haiku-compat" \
    ./configure \
        --disable-shared --enable-static \
        --prefix="${INSTALL_DIR}/curl" \
        --without-ssl \
        --host=x86_64-unknown-haiku \
        --disable-debug \
        --enable-http --enable-ftp --disable-file --disable-ldap --disable-ldaps \
        --disable-rtsp --disable-dict --disable-telnet --disable-tftp \
        --disable-pop3 --disable-imap --disable-smtp \
        --disable-manual \
        --disable-sspi --disable-crypto-auth --disable-cookies \
        --without-gnutls --without-polarssl --without-nss \
        --without-libssh2 --without-librtmp --without-libidn \
        --without-zlib --without-brotli --without-zstd \
        --disable-ipv6 \
        --without-libpsl

    echo "Building curl..."
    make -j$(nproc)
    make install

    cd "${BUILD_PREBUILT_DIR}"

    # Copy curl library to output
    echo "Copying curl library to ${PREBUILT_DIR}/"
    if [ -f "${INSTALL_DIR}/curl/lib/libcurl.a" ]; then
        cp "${INSTALL_DIR}/curl/lib/libcurl.a" "${PREBUILT_DIR}/"
    elif [ -f "${CURL_SRC}/lib/.libs/libcurl.a" ]; then
        cp "${CURL_SRC}/lib/.libs/libcurl.a" "${PREBUILT_DIR}/"
    fi
    echo "  Copied: libcurl.a"

    echo ""
    echo "Prebuilt libraries build complete."
else
    echo "Prebuilt Haiku x86_64 libraries already present."
fi

# ---------------------------------------------------------------------------
# Ensure libicudata.a contains REAL ICU data (not ICU's stubdata archive)
# A stub makes every ICU resource lookup fail (break iterators, collators,
# formatters) - word selection and string nativize silently break / crash.
# ---------------------------------------------------------------------------
ICUDATA_A="${PREBUILT_DIR}/libicudata.a"
ICUDATA_DAT="${INSTALL_DIR}/icu/share/icu/58.2/icudt58l.dat"

if [ ! -f "${ICUDATA_A}" ] || [ "$(stat -c %s "${ICUDATA_A}")" -lt 1000000 ]; then
    log "libicudata.a is missing or a stub - packaging real ICU data"
    ICUDATA_FIXED=0
    if [ -f "${ICUDATA_DAT}" ]; then
        ICUDATA_TMPD=$(mktemp -d)
        cp "${ICUDATA_DAT}" "${ICUDATA_TMPD}/icudt58l.dat"
        if (cd "${ICUDATA_TMPD}" && \
            ${CROSS_OBJCOPY} -I binary -O elf64-x86-64 -B i386:x86-64 icudt58l.dat icudt58l_dat.o && \
            ${CROSS_OBJCOPY} --redefine-sym _binary_icudt58l_dat_start=icudt58_dat icudt58l_dat.o); then
            (cd "${ICUDATA_TMPD}" && \
             ${CROSS_OBJCOPY} --strip-symbol=_binary_icudt58l_dat_end \
                              --strip-symbol=_binary_icudt58l_dat_size icudt58l_dat.o) 2>/dev/null || true
            ${CROSS_AR} rcs "${ICUDATA_A}" "${ICUDATA_TMPD}/icudt58l_dat.o" && ICUDATA_FIXED=1
        fi
        rm -rf "${ICUDATA_TMPD}"
    fi
    # Fallback: reuse the linux x86_64 data archive - it is a plain ELF data
    # blob (bytes only, no code) so it is compatible with Haiku x86_64
    if [ "${ICUDATA_FIXED}" -eq 0 ] && \
       [ -f "${SCRIPT_DIR}/prebuilt/build/icu-58.2-linux-x86_64/lib/libicudata.a" ]; then
        cp "${SCRIPT_DIR}/prebuilt/build/icu-58.2-linux-x86_64/lib/libicudata.a" "${ICUDATA_A}"
        echo "  Copied real icudata from linux-x86_64 build (arch-generic data blob)"
    fi
fi

echo ""
echo "Contents of ${PREBUILT_DIR}/:"
ls -la "${PREBUILT_DIR}/"

# ---------------------------------------------------------------------------
# Create stub X11/Xext libraries (Haiku doesn't have native X11; the engine
# uses dynamic dlopen() stubs for X11, so empty .a files satisfy the linker.
# At runtime on Haiku, xlibe provides the actual X11 implementation.)
# ---------------------------------------------------------------------------
log "CREATING X11/XEXT STUB LIBRARIES"
mkdir -p "${PREBUILT_DIR}"
for stublib in libX11 libXext; do
    if [ ! -f "${PREBUILT_DIR}/${stublib}.a" ]; then
        echo "int __${stublib}_stub_placeholder = 0;" | \
            ${CROSS_CC} --sysroot="${SYSROOT}" ${HAIKU_INCLUDES} -x c - -c -o "${BUILD_PREBUILT_DIR}/${stublib}_stub.o" 2>/dev/null
        ${CROSS_AR} rcs "${PREBUILT_DIR}/${stublib}.a" "${BUILD_PREBUILT_DIR}/${stublib}_stub.o"
        echo "  Created stub: ${stublib}.a"
    else
        echo "  Stub already exists: ${stublib}.a"
    fi
done

# ---------------------------------------------------------------------------
# Configure the build
# ---------------------------------------------------------------------------
log "CONFIGURING BUILD (GYP)"

# Set cross-compilation environment for GYP/make
export CC="${CROSS_CC}"
export CXX="${CROSS_CXX}"
export AR="${CROSS_AR}"
export RANLIB="${CROSS_RANLIB}"
export STRIP="${CROSS_STRIP}"
export OBJCOPY="${CROSS_OBJCOPY}"

# Haiku-specific compile flags:
# - Use the bundled thirdparty headers for GTK2/GDK2/X11 (not Haiku's GTK3)
# - Use Haiku sysroot for POSIX headers and libc
# - Define __HAIKU__ for platform detection
# - The engine uses TARGET_PLATFORM_LINUX code paths since Haiku provides
#   the same X11/Pango/GTK APIs via xlibe and HaikuPorts
export CFLAGS="-fPIC -O2 \
    -D__HAIKU__ \
    -D__LITTLE_ENDIAN__ \
    --sysroot=${SYSROOT} \
    -I${SCRIPT_DIR}/thirdparty/headers/linux/include \
    ${HAIKU_INCLUDES}"

export CXXFLAGS="-fPIC -O2 \
    -D__HAIKU__ \
    -D__LITTLE_ENDIAN__ \
    --sysroot=${SYSROOT} \
    -I${SCRIPT_DIR}/thirdparty/headers/linux/include \
    ${HAIKU_INCLUDES}"

# Linker flags: use Haiku sysroot and stub libraries
export LDFLAGS="--sysroot=${SYSROOT} \
    -L${PREBUILT_DIR} \
    ${HAIKU_LIBPATHS} \
    -lroot -lbe -lnetwork -lm -lpthread"

echo "Running: ./config.sh --platform haiku-x86_64 --generator-output ${BUILD_DIR}"
echo ""

cd "${SCRIPT_DIR}"
./config.sh --platform haiku-x86_64 --generator-output "${BUILD_DIR}"

echo ""
echo "GYP configuration complete."

# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------
log "BUILDING (make standalone development)"

echo "Running: make -C ${BUILD_DIR} BUILDTYPE=${BUILDTYPE} -j$(nproc) standalone development"
echo ""

make -C "${BUILD_DIR}" BUILDTYPE="${BUILDTYPE}" -j$(nproc) standalone development

# ---------------------------------------------------------------------------
# Compile the Haiku native file dialog (BFilePanel) separately, since it
# uses Haiku Application Kit headers that conflict with the engine's
# prefix.h.  We compile it as a shared library that gets bundled with
# the standalone and loaded via dlopen() at runtime.
# ---------------------------------------------------------------------------
log "COMPILING HAIKU NATIVE FILE DIALOG"

HAIKU_DIALOG_SRC="${SCRIPT_DIR}/engine/src/haiku_file_dialog.cpp"
HAIKU_DIALOG_LIB="${RUNTIME_DIR}/lib/libhaiku_file_dialog.so"

mkdir -p "$(dirname "${HAIKU_DIALOG_LIB}")"

echo "Compiling haiku_file_dialog.cpp as shared library..."
${CROSS_CXX} -std=gnu++11 -fno-exceptions -fno-rtti -fPIC -shared -O2 \
    --sysroot="${SYSROOT}" \
    -I${SYSROOT}/develop/headers \
    -I${SYSROOT}/develop/headers/posix \
    -I${SYSROOT}/develop/headers/os \
    -I${SYSROOT}/develop/headers/os/app \
    -I${SYSROOT}/develop/headers/os/storage \
    -I${SYSROOT}/develop/headers/os/support \
    -o "${HAIKU_DIALOG_LIB}" "${HAIKU_DIALOG_SRC}" \
    -L${SYSROOT}/develop/lib \
    -L${SYSROOT}/boot/system/develop/lib \
    -ltracker -lbe -lroot 2>&1

if [ ! -f "${HAIKU_DIALOG_LIB}" ]; then
    echo "ERROR: Failed to compile haiku_file_dialog.cpp"
    exit 1
fi
echo "  Built: ${HAIKU_DIALOG_LIB}"
echo "  Size:  $(du -h "${HAIKU_DIALOG_LIB}" | cut -f1)"

# ---------------------------------------------------------------------------
# Compile the Haiku native menu/tooltip bridge (BPopUpMenu + borderless
# BWindow tooltip) separately, for the same reason as the file dialog:
# the Haiku Interface Kit headers conflict with the engine's prefix.h.
# The engine loads it via dlopen() at runtime (see haiku-menus.cpp).
# ---------------------------------------------------------------------------
log "COMPILING HAIKU NATIVE MENU/TOOLTIP BRIDGE"

HAIKU_MENU_SRC="${SCRIPT_DIR}/engine/src/haiku_menu_bridge.cpp"
HAIKU_MENU_LIB="${RUNTIME_DIR}/lib/libhaiku_menus.so"

mkdir -p "$(dirname "${HAIKU_MENU_LIB}")"

echo "Compiling haiku_menu_bridge.cpp as shared library..."
# NOTE: RTTI must be enabled - BWindow::DispatchMessage dynamic_casts
# views/handlers internally, which crashes on classes built -fno-rtti.
${CROSS_CXX} -std=gnu++11 -fno-exceptions -fPIC -shared -O2 \
    --sysroot="${SYSROOT}" \
    -I${SYSROOT}/develop/headers \
    -I${SYSROOT}/develop/headers/posix \
    -I${SYSROOT}/develop/headers/os \
    -I${SYSROOT}/develop/headers/os/app \
    -I${SYSROOT}/develop/headers/os/interface \
    -I${SYSROOT}/develop/headers/os/storage \
    -I${SYSROOT}/develop/headers/os/support \
    -o "${HAIKU_MENU_LIB}" "${HAIKU_MENU_SRC}" \
    -L${SYSROOT}/develop/lib \
    -L${SYSROOT}/boot/system/develop/lib \
    -lbe -lroot 2>&1

if [ ! -f "${HAIKU_MENU_LIB}" ]; then
    echo "ERROR: Failed to compile haiku_menu_bridge.cpp"
    exit 1
fi
echo "  Built: ${HAIKU_MENU_LIB}"
echo "  Size:  $(du -h "${HAIKU_MENU_LIB}" | cut -f1)"

# ---------------------------------------------------------------------------
# Compile the Haiku UI colour helper (ui_color() wrapper) the same way -
# the engine dlopens it to fetch the themed panel background pixel so
# window backgrounds follow the system theme instead of a fixed grey.
# ---------------------------------------------------------------------------
log "COMPILING HAIKU UI COLOUR HELPER"

HAIKU_UICOLOR_SRC="${SCRIPT_DIR}/engine/src/haiku_ui_color.cpp"
HAIKU_UICOLOR_LIB="${RUNTIME_DIR}/lib/libhaiku_ui_color.so"

mkdir -p "$(dirname "${HAIKU_UICOLOR_LIB}")"

echo "Compiling haiku_ui_color.cpp as shared library..."
${CROSS_CXX} -std=gnu++11 -fPIC -shared -O2 \
    --sysroot="${SYSROOT}" \
    -I${SYSROOT}/develop/headers \
    -I${SYSROOT}/develop/headers/os \
    -I${SYSROOT}/develop/headers/os/interface \
    -o "${HAIKU_UICOLOR_LIB}" "${HAIKU_UICOLOR_SRC}" \
    -L${SYSROOT}/develop/lib \
    -L${SYSROOT}/boot/system/develop/lib \
    -lbe -lroot 2>&1

if [ ! -f "${HAIKU_UICOLOR_LIB}" ]; then
    echo "ERROR: Failed to compile haiku_ui_color.cpp"
    exit 1
fi
echo "  Built: ${HAIKU_UICOLOR_LIB}"

# ---------------------------------------------------------------------------
# Compile the Haiku audio player (BSoundPlayer wrapper) the same way -
# the engine dlopens it from lnxaudio.cpp.  Exceptions stay enabled
# because BSoundPlayer's constructor throws sound_error on failure.
# ---------------------------------------------------------------------------
log "COMPILING HAIKU AUDIO PLAYER"

HAIKU_AUDIO_SRC="${SCRIPT_DIR}/engine/src/haiku_audio_player.cpp"
HAIKU_AUDIO_LIB="${RUNTIME_DIR}/lib/libhaiku_audio.so"

mkdir -p "$(dirname "${HAIKU_AUDIO_LIB}")"

echo "Compiling haiku_audio_player.cpp as shared library..."
${CROSS_CXX} -std=gnu++11 -fPIC -shared -O2 \
    --sysroot="${SYSROOT}" \
    -I${SYSROOT}/develop/headers \
    -I${SYSROOT}/develop/headers/posix \
    -I${SYSROOT}/develop/headers/os \
    -o "${HAIKU_AUDIO_LIB}" "${HAIKU_AUDIO_SRC}" \
    -L${SYSROOT}/develop/lib \
    -L${SYSROOT}/boot/system/develop/lib \
    -lmedia -lbe -lroot 2>&1

if [ ! -f "${HAIKU_AUDIO_LIB}" ]; then
    echo "ERROR: Failed to compile haiku_audio_player.cpp"
    exit 1
fi
echo "  Built: ${HAIKU_AUDIO_LIB}"

# ---------------------------------------------------------------------------
# Compile the Haiku video player (BMediaFile/BMediaTrack decoder) the same
# way - the engine dlopens it from player-legacy.cpp.  Native decode is
# required on Haiku because mplayer's 'haiku' vo cannot honor -wid (xlibe
# XIDs are process-local), so video must be decoded in-process to appear
# inside the player object.
# ---------------------------------------------------------------------------
log "COMPILING HAIKU VIDEO PLAYER"

HAIKU_VIDEO_SRC="${SCRIPT_DIR}/engine/src/haiku_video_player.cpp"
HAIKU_VIDEO_LIB="${RUNTIME_DIR}/lib/libhaiku_video.so"

echo "Compiling haiku_video_player.cpp as shared library..."
${CROSS_CXX} -std=gnu++11 -fPIC -shared -O2 \
    --sysroot="${SYSROOT}" \
    -I${SYSROOT}/develop/headers \
    -I${SYSROOT}/develop/headers/posix \
    -I${SYSROOT}/develop/headers/os \
    -o "${HAIKU_VIDEO_LIB}" "${HAIKU_VIDEO_SRC}" \
    -L${SYSROOT}/develop/lib \
    -L${SYSROOT}/boot/system/develop/lib \
    -lmedia -lbe -lroot 2>&1

if [ ! -f "${HAIKU_VIDEO_LIB}" ]; then
    echo "ERROR: Failed to compile haiku_video_player.cpp"
    exit 1
fi
echo "  Built: ${HAIKU_VIDEO_LIB}"

# ---------------------------------------------------------------------------
# Locate and verify the output
# ---------------------------------------------------------------------------
log "BUILD COMPLETE"

STANDALONE="${BUILD_DIR}/out/${BUILDTYPE}/standalone-community"

if [ -f "${STANDALONE}" ]; then
    echo "  Output: ${STANDALONE}"
    echo "  Size:   $(du -h "${STANDALONE}" | cut -f1)"
    echo "  Arch:   $(file "${STANDALONE}")"
    echo ""

    # Verify it's actually x86_64 Haiku
    if ! file "${STANDALONE}" | grep -q "x86-64"; then
        echo "WARNING: Binary does not appear to be x86-64!"
        file "${STANDALONE}"
    fi

    # Strip debug symbols for release builds
    if [ "${BUILDTYPE}" = "Release" ]; then
        echo "=== STRIPPING DEBUG SYMBOLS ==="
        echo "Before: $(du -h "${STANDALONE}" | cut -f1)"
        ${CROSS_STRIP} --strip-debug "${STANDALONE}"
        echo "After:  $(du -h "${STANDALONE}" | cut -f1)"
        echo ""
    fi

    # Copy to Runtime directory
    log "COPYING TO RUNTIME: ${RUNTIME_DIR}/"
    mkdir -p "${RUNTIME_DIR}"
    cp "${STANDALONE}" "${RUNTIME_DIR}/Standalone"
    chmod +x "${RUNTIME_DIR}/Standalone"
    echo "  Copied: Standalone"

    # The IDE binary (development target) - this is what gets deployed to
    # the VM's livecodecommunity-741-x64/oxtl7 for testing.
    OXTL7="${BUILD_DIR}/out/${BUILDTYPE}/oxtl7"
    if [ -f "${OXTL7}" ]; then
        if [ "${BUILDTYPE}" = "Release" ]; then
            ${CROSS_STRIP} --strip-debug "${OXTL7}"
        fi
        cp "${OXTL7}" "${RUNTIME_DIR}/oxtl7"
        chmod +x "${RUNTIME_DIR}/oxtl7"
        echo "  Copied: oxtl7 ($(du -h "${RUNTIME_DIR}/oxtl7" | cut -f1))"
    else
        echo "  WARNING: oxtl7 not found at ${OXTL7}"
    fi

    # -----------------------------------------------------------------------
    # Embed application icon resources (ICON/MICN bitmaps from
    # engine/rsrc/oxtl7-icon.rdef) so the file's icon shows in Tracker/Deskbar.
    # Regenerate the rdef with: util/png_to_haiku_icons.py <png> <rdef>
    # -----------------------------------------------------------------------
    HOSTTOOLS="${HAIKU_CROSS_DIR}/hosttools"
    ICON_RDEF="${SCRIPT_DIR}/engine/rsrc/oxtl7-icon.rdef"
    if [ -x "${HOSTTOOLS}/rc" ] && [ -x "${HOSTTOOLS}/xres" ] \
            && [ -f "${ICON_RDEF}" ]; then
        ICON_RSRC="${BUILD_DIR}/out/${BUILDTYPE}/oxtl7-icon.rsrc"
        if LD_LIBRARY_PATH="${HOSTTOOLS}" "${HOSTTOOLS}/rc" \
                -o "${ICON_RSRC}" "${ICON_RDEF}"; then
            for bin in "${RUNTIME_DIR}/Standalone" "${RUNTIME_DIR}/oxtl7"; do
                if [ -f "${bin}" ]; then
                    LD_LIBRARY_PATH="${HOSTTOOLS}" "${HOSTTOOLS}/xres" \
                        -o "${bin}" "${ICON_RSRC}"
                    echo "  Embedded icon: $(basename "${bin}")"
                fi
            done
        else
            echo "  WARNING: rc failed to compile ${ICON_RDEF}"
        fi
    else
        echo "  (icon embedding skipped: rc/xres/oxtl7-icon.rdef missing)"
    fi

    # -----------------------------------------------------------------------
    # Build supplement libraries (X11/XRender/Cairo compatibility shims)
    # -----------------------------------------------------------------------
    log "BUILDING SUPPLEMENT LIBRARIES"
    SUPP_SRC="${PREBUILT_DIR}/src"
    SUPP_OUT="${RUNTIME_DIR}/lib"
    mkdir -p "${SUPP_OUT}"

    # Include paths for X11 and cairo headers (bundled thirdparty headers)
    SUPP_CFLAGS="-fPIC -shared \
        --sysroot=${SYSROOT} \
        ${HAIKU_INCLUDES} \
        -I${SCRIPT_DIR}/thirdparty/headers/linux/include \
        -I${SCRIPT_DIR}/thirdparty/headers/linux/include/cairo \
        -I${SCRIPT_DIR}/thirdparty/libcairo/src \
        -I${SCRIPT_DIR}/thirdparty/libfreetype/include"

    for supp in x11_supplement xrender_supplement cairo_xlib_stubs; do
        if [ -f "${SUPP_SRC}/${supp}.c" ]; then
            # Capitalize the first letter after "lib" to match preloader expectations
            # x11_supplement -> libX11_supplement.so
            # xrender_supplement -> libXrender_supplement.so
            # cairo_xlib_stubs -> libcairo_xlib_stubs.so (already lowercase)
            if [ "${supp}" = "x11_supplement" ]; then
                out_name="libX11_supplement.so"
            elif [ "${supp}" = "xrender_supplement" ]; then
                out_name="libXrender_supplement.so"
            else
                out_name="lib${supp}.so"
            fi
            echo "  Building ${out_name}..."
            ${CROSS_CC} ${SUPP_CFLAGS} -o "${SUPP_OUT}/${out_name}" \
                "${SUPP_SRC}/${supp}.c" 2>&1 || \
                echo "  WARNING: Failed to build ${out_name}"
        else
            echo "  WARNING: ${SUPP_SRC}/${supp}.c not found"
        fi
    done

    # Copy externals from x86-64 if not already present
    if [ ! -d "${RUNTIME_DIR}/Externals" ]; then
        SOURCE_RUNTIME="ide/Tools/Runtime/Linux/x86-64"
        if [ -d "${SOURCE_RUNTIME}/Externals" ]; then
            cp -R "${SOURCE_RUNTIME}/Externals" "${RUNTIME_DIR}/Externals"
            echo "  Copied: Externals/ (from Linux x86-64 — will need Haiku-specific externals)"
        fi
    fi

    # Copy support files if not already present
    if [ ! -d "${RUNTIME_DIR}/Support" ]; then
        SOURCE_RUNTIME="ide/Tools/Runtime/Linux/x86-64"
        if [ -d "${SOURCE_RUNTIME}/Support" ]; then
            cp -R "${SOURCE_RUNTIME}/Support" "${RUNTIME_DIR}/Support"
            echo "  Copied: Support/"
        fi
    fi

    echo ""
    echo "Runtime directory:"
    ls -la "${RUNTIME_DIR}/"
else
    echo "ERROR: standalone-community not found at expected location"
    echo "Check ${BUILD_DIR}/out/${BUILDTYPE}/ for build artifacts"
    exit 1
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
log "BUILD SUMMARY"

echo "Standalone engine built for Haiku x86_64:"
echo "  Binary:  ${RUNTIME_DIR}/Standalone"
echo "  Size:    $(du -h "${RUNTIME_DIR}/Standalone" | cut -f1)"
echo "  Arch:    $(file "${RUNTIME_DIR}/Standalone" | sed 's/.*: //')"
if [ -f "${RUNTIME_DIR}/oxtl7" ]; then
echo "  IDE:     ${RUNTIME_DIR}/oxtl7 ($(du -h "${RUNTIME_DIR}/oxtl7" | cut -f1))"
fi
echo ""
echo "Prebuilt libraries: ${PREBUILT_DIR}/"
echo "Build directory:     ${BUILD_DIR}"
echo ""

# Clean up generated IDE log
rm -f "${SCRIPT_DIR}/ide/environment_log.txt" 2>/dev/null || true

echo "=== build-haiku-x86_64.sh finished ==="
