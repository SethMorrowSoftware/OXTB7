#!/bin/bash
# Builds the OXTB7 engines and externals for Haiku x86_64, cross-compiled
# on Linux x86_64 with Haiku's own GCC.
#
# The same steps run on a developer's machine and in CI
# (.github/workflows/build-haiku.yml):
#
#   1. set up Haiku's cross compiler and an R1/beta5 sysroot
#      (tools/haiku_sysroot.py; $HAIKU_CROSS_DIR, by default
#      prebuilt/haiku-additional-support/haiku-cross)
#   2. fetch the prebuilt OpenSSL, Curl and ICU libraries (tools/prebuilts.py)
#   3. generate the makefiles with gyp, through config.sh, and build them
#   4. build the Haiku helper libraries the engine loads when it runs
#      (native file, colour and menu windows, theme colours, sound and
#      video) into haiku-x86_64-bin/lib/, add OXT Lite 7's X11 and GTK 2
#      libraries (thirdparty/haiku-runtime), and give the engines their icon
#
# The engines and externals land in haiku-x86_64-bin/; tools/package.py
# makes the IDE folder from them, with lib/ beside each engine (Haiku's
# loader looks in the program's own lib/ folder).
#
# Usage: tools/build-haiku.sh [--debug] [--jobs N] [--skip-fetch] [targets...]
# With no targets, everything is built ("all").
#
# Packages needed on Debian or Ubuntu:
#   build-essential python3 perl bison flex pkg-config unzip

set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

BUILDTYPE=Release
JOBS="$(nproc 2>/dev/null || echo 2)"
FETCH=1
TARGETS=()

while [ $# -gt 0 ]; do
    case "$1" in
        --debug) BUILDTYPE=Debug; shift ;;
        --jobs) JOBS="$2"; shift 2 ;;
        --skip-fetch) FETCH=0; shift ;;
        -h|--help) sed -n '2,26p' "$0"; exit 0 ;;
        -*) echo "unknown option: $1" >&2; exit 2 ;;
        *) TARGETS+=("$1"); shift ;;
    esac
done
[ ${#TARGETS[@]} -gt 0 ] || TARGETS=(all)

echo "== OXTB7 Haiku build: x86_64 $BUILDTYPE, $JOBS jobs"

export HAIKU_CROSS_DIR="${HAIKU_CROSS_DIR:-$ROOT/prebuilt/haiku-additional-support/haiku-cross}"
echo "== Haiku's cross compiler and sysroot: $HAIKU_CROSS_DIR"
python3 tools/haiku_sysroot.py "$HAIKU_CROSS_DIR"
SYSROOT="$HAIKU_CROSS_DIR/sysroot"
HOSTTOOLS="$HAIKU_CROSS_DIR/hosttools"
# config/haiku.gypi reads this for its include paths
export HAIKU_SYSROOT="$SYSROOT"

if [ "$FETCH" = 1 ]; then
    echo "== Fetching prebuilt libraries"
    python3 tools/prebuilts.py fetch haiku-x86_64
fi
PREBUILT="$ROOT/prebuilt/lib/haiku/x86_64"

P="$HAIKU_CROSS_DIR/cross-tools-x86_64/bin/x86_64-unknown-haiku"
export CC="$P-gcc" CXX="$P-g++" LINK="$P-g++" AR="$P-ar" RANLIB="$P-ranlib"
export STRIP="$P-strip" OBJCOPY="$P-objcopy" OBJDUMP="$P-objdump"
export CC_host="${CC_host:-gcc}" CXX_host="${CXX_host:-g++}" LINK_host="${LINK_host:-g++}" AR_host="${AR_host:-ar}"
# The ICU headers need C++11
export CXX_STD=gnu++11

H="$SYSROOT/develop/headers"
HAIKU_INCLUDES="-I$H -I$H/posix -I$H/os -I$H/config -I$H/glibc -I$H/bsd"
HAIKU_LIBPATHS="-L$SYSROOT/develop/lib -L$HAIKU_CROSS_DIR/cross-tools-x86_64/x86_64-unknown-haiku/lib"

# The engine reaches X11 through Xlibe and dlopen(); the kernel's -lX11,
# -lXext and -ldl are met by empty libraries (Haiku's libroot has dlopen)
for stub in libX11 libXext libdl; do
    if [ ! -f "$PREBUILT/$stub.a" ]; then
        echo "int __${stub}_stub_placeholder = 0;" | "$CC" --sysroot="$SYSROOT" -x c - -c -o "$PREBUILT/$stub.o"
        "$AR" rcs "$PREBUILT/$stub.a" "$PREBUILT/$stub.o"
        rm -f "$PREBUILT/$stub.o"
    fi
done

# The bundled GTK2/GDK2 headers, as on Linux, and Haiku's own
export CFLAGS="-fPIC -O2 -D__HAIKU__ -D__LITTLE_ENDIAN__ --sysroot=$SYSROOT -I$ROOT/thirdparty/headers/linux/include $HAIKU_INCLUDES"
export CXXFLAGS="$CFLAGS"
export LDFLAGS="--sysroot=$SYSROOT -L$PREBUILT $HAIKU_LIBPATHS -lroot -lbe -lnetwork -lm -lpthread"

echo "== Generating makefiles"
./config.sh --platform haiku-x86_64

echo "== Building ${TARGETS[*]}"
make -C build-haiku-x86_64/livecode BUILDTYPE="$BUILDTYPE" -j"$JOBS" "${TARGETS[@]}"

OUT="$ROOT/haiku-x86_64-bin"
LIB="$OUT/lib"
mkdir -p "$LIB"

# The helpers use Haiku's Application and Interface Kits, whose headers
# clash with the engine's, so each is its own library the engine dlopen()s.
# (name, extra compiler flags, libraries). The menu bridge needs RTTI
# (BWindow::DispatchMessage dynamic_casts); the sound player needs
# exceptions (BSoundPlayer throws on failure).
echo "== Haiku helper libraries"
helper() {
    local src="$1" out="$2" flags="$3" libs="$4"
    "$CXX" -std=gnu++11 -fPIC -shared -O2 $flags --sysroot="$SYSROOT" \
        -I"$H" -I"$H/posix" -I"$H/os" -I"$H/os/app" -I"$H/os/interface" \
        -I"$H/os/storage" -I"$H/os/support" -I"$H/os/media" \
        -o "$LIB/$out" "engine/src/$src" -L"$SYSROOT/develop/lib" $libs
    echo "   lib/$out"
}
helper haiku_file_dialog.cpp libhaiku_file_dialog.so "-fno-exceptions -fno-rtti" "-ltracker -lbe -lroot"
helper haiku_color_dialog.cpp libhaiku_color_dialog.so "-fno-exceptions -fno-rtti" "-lbe -lroot"
helper haiku_menu_bridge.cpp libhaiku_menus.so "-fno-exceptions" "-lbe -lroot"
helper haiku_ui_color.cpp libhaiku_ui_color.so "" "-lbe -lroot"
helper haiku_audio_player.cpp libhaiku_audio.so "" "-lmedia -lbe -lroot"
helper haiku_video_player.cpp libhaiku_video.so "" "-lmedia -lbe -lroot"

# What Xlibe does not have of X11 (thirdparty/haiku-runtime/src): OXT Lite
# 7's supplements, and stand-ins for XRender, Xft and Xinerama
x11_library() {
    local src="$1" out="$2"
    shift 2
    "$CC" -fPIC -shared -O2 --sysroot="$SYSROOT" $HAIKU_INCLUDES \
        -I"$ROOT/thirdparty/headers/linux/include" \
        -I"$ROOT/thirdparty/headers/linux/include/cairo" \
        -I"$ROOT/thirdparty/libcairo/src" -I"$ROOT/thirdparty/libfreetype/include" \
        "$@" -o "$LIB/$out" "$ROOT/thirdparty/haiku-runtime/src/$src"
    echo "   lib/$out"
}
x11_library x11_supplement.c libX11_supplement.so
x11_library xrender_supplement.c libXrender_supplement.so
x11_library cairo_xlib_stubs.c libcairo_xlib_stubs.so
x11_library xrender_stub.c libXrender.so -Wl,-soname,libXrender.so
x11_library xft_stub.c libXft.so
x11_library xinerama_stub.c libXinerama.so

# OXT Lite 7's X11 and GTK 2 libraries for Haiku (thirdparty/haiku-runtime),
# under the names the engine and each other ask for
echo "== X11 and GTK 2 for Haiku"
for f in "$ROOT"/thirdparty/haiku-runtime/x86_64/*.so; do
    cp "$f" "$LIB/"
done
( cd "$LIB"
  ln -sf libX11.so libX11.so.6
  ln -sf libXext.so libXext.so.6
  ln -sf libatk-1.0.so libatk-1.0.so.0
  ln -sf libgdk-x11-2.0.so libgdk-x11-2.0.so.0
  ln -sf libgtk-x11-2.0.so libgtk-x11-2.0.so.0 )

# Their licences, and where their sources are. A standalone carries lib/, so
# they go in it: Save as Standalone copies the whole folder
mkdir -p "$LIB/licenses"
cp "$ROOT"/thirdparty/haiku-runtime/licenses/*.txt "$LIB/licenses/"
cp "$ROOT/thirdparty/libcairo/docs/COPYING-LGPL-2.1" "$LIB/licenses/LGPL-2.1.txt"

# The engines' icon in Tracker and Deskbar
RDEF="$ROOT/engine/rsrc/oxtb7-icon.rdef"
if [ -f "$RDEF" ]; then
    echo "== The engines' icon"
    RSRC="$ROOT/build-haiku-x86_64/oxtb7-icon.rsrc"
    LD_LIBRARY_PATH="$HOSTTOOLS" "$HOSTTOOLS/rc" -o "$RSRC" "$RDEF"
    for bin in oxtb7 standalone-community installer; do
        if [ -f "$OUT/$bin" ]; then
            LD_LIBRARY_PATH="$HOSTTOOLS" "$HOSTTOOLS/xres" -o "$OUT/$bin" "$RSRC"
        fi
    done
fi

echo "== Done: haiku-x86_64-bin"
ls -1 "$OUT" | sed 's/^/   /'
