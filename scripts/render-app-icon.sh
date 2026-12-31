#!/bin/bash
# 从 BlueMateIcon.appIconPNGData 重新生成 Resources/AppIcon.icns
set -euo pipefail
cd "$(dirname "$0")/.."

swift build
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
.build/debug/BlueMate --render-icon "$TMP/icon-1024.png"

ICONSET="$TMP/AppIcon.iconset"
mkdir -p "$ICONSET"
for spec in \
  "16 icon_16x16" \
  "32 icon_16x16@2x" \
  "32 icon_32x32" \
  "64 icon_32x32@2x" \
  "128 icon_128x128" \
  "256 icon_128x128@2x" \
  "256 icon_256x256" \
  "512 icon_256x256@2x" \
  "512 icon_512x512" \
  "1024 icon_512x512@2x"; do
  set -- $spec
  sips -z "$1" "$1" "$TMP/icon-1024.png" --out "$ICONSET/$2.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o Resources/AppIcon.icns
echo "Updated: $(pwd)/Resources/AppIcon.icns"
