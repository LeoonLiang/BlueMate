#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release

APP="dist/BlueMate.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/BlueMate "$APP/Contents/MacOS/BlueMate"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/Headphones "$APP/Contents/Resources/"
for dir in Resources/*.lproj; do
  [ -d "$dir" ] && cp -R "$dir" "$APP/Contents/Resources/"
done
codesign --force --sign - "$APP" >/dev/null 2>&1

echo "Built: $(pwd)/$APP"
