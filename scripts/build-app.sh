#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release

APP="dist/BlueMate.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/BlueMate "$APP/Contents/MacOS/BlueMate"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp -R Resources/Artworks "$APP/Contents/Resources/"
for dir in Resources/*.lproj; do
  [ -d "$dir" ] && cp -R "$dir" "$APP/Contents/Resources/"
done
clang -Os -mmacosx-version-min=13.0 -framework Foundation -framework IOBluetooth \
  Vendor/blueutil/blueutil.m -o "$APP/Contents/Resources/blueutil"
cp Vendor/blueutil/LICENSE.txt "$APP/Contents/Resources/blueutil-LICENSE.txt"
find "$APP" -name .DS_Store -delete
codesign --force --sign - "$APP" >/dev/null 2>&1

echo "Built: $(pwd)/$APP"
