#!/bin/bash
# 把 dist/BlueMate.app 打成拖拽安装用 DMG（内含 Applications 替身）
set -euo pipefail
cd "$(dirname "$0")/.."

APP="dist/BlueMate.app"
OUT="${1:-dist/BlueMate.dmg}"
VOLNAME="BlueMate"

if [ ! -d "$APP" ]; then
  echo "缺少 $APP，请先运行 ./scripts/build-app.sh" >&2
  exit 1
fi

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
cp -R "$APP" "$STAGING/BlueMate.app"
ln -s /Applications "$STAGING/Applications"

mkdir -p "$(dirname "$OUT")"
rm -f "$OUT"
hdiutil create -volname "$VOLNAME" -srcfolder "$STAGING" -ov -format UDZO -quiet "$OUT"

echo "Built: $OUT"
