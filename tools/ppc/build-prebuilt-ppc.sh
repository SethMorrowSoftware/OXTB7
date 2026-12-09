#!/bin/sh
# Build ICU 58.2 + OpenSSL 1.1.1w as ppc static libs for Tiger 10.4,
# installed to oxtl7-ppc/prebuilt/lib/mac/ matching the gyp layout.
set -x
cd ~/oxtl7-ppc || exit 1
export MACOSX_DEPLOYMENT_TARGET=10.4
mkdir -p prebuilt/lib/mac out/install

# ---------- ICU 58.2 ----------
if [ ! -f prebuilt/lib/mac/libicuuc.a ]; then
  tar -xzf icu4c-58_2-src.tgz
  cd icu
  ./source/runConfigureICU MacOSX \
      --enable-static --disable-shared \
      --with-data-packaging=static \
      --disable-samples --disable-tests --disable-extras \
      --prefix="$PWD/../../out/install/icu" \
      CXX="/Developer/usr/bin/g++-4.0" CC="/Developer/usr/bin/gcc-4.0" \
      || exit 1
  make -j1 || exit 1
  make install || exit 1
  cd ~/oxtl7-ppc
  for l in icudata icui18n icuio icutu icuuc; do
    cp "out/install/icu/lib/lib$l.a" prebuilt/lib/mac/ || echo "MISSING $l"
  done
fi

# ---------- OpenSSL 1.1.1w ----------
if [ ! -f prebuilt/lib/mac/libcustomssl.a ]; then
  tar -xzf openssl-1.1.1w.tar.gz
  cd openssl-1.1.1w
  ./Configure darwin-ppc-cc \
      no-shared no-idea no-rc5 no-ssl3 no-comp no-engine no-asm \
      --prefix="$PWD/../../out/install/openssl" \
      || exit 1
  make -j1 build_libs || exit 1
  cd ~/oxtl7-ppc
  cp openssl-1.1.1w/libcrypto.a openssl-1.1.1w/libssl.a prebuilt/lib/mac/
  cp openssl-1.1.1w/libcrypto.a prebuilt/lib/mac/libcustomcrypto.a
  cp openssl-1.1.1w/libssl.a   prebuilt/lib/mac/libcustomssl.a
fi

echo "PREBUILT DONE"
ls -la prebuilt/lib/mac/
