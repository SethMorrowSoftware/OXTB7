#!/bin/sh
cd ~/tiger-build
for spec in "revxml revxml" "revzip revzip" "revdb revdb" "revdb dbsqlite" "revdb dbmysql" "revdb dbpostgresql" "revdb dbodbc" "revspeech revspeech" "revpdfprinter revpdfprinter" "revbrowser revbrowser" "revfont revfont" "lcidlc lcidlc"; do
  set -- $spec
  echo "===== BUILDING $1/$2 ====="
  (cd $1 && xcodebuild -project $1.xcodeproj -target "$2" -configuration Release SDKROOT=/Developer/SDKs/MacOSX10.4u.sdk MACOSX_DEPLOYMENT_TARGET=10.4 GCC_VERSION=4.0 ARCHS=ppc 2>&1)
  echo "===== DONE $1/$2 rc=$? ====="
done
