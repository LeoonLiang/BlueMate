#!/bin/bash
# 发布新版本：./scripts/release.sh 1.1.0
# 把 CHANGELOG.md 的 [Unreleased] 段落固化为该版本，更新 Info.plist，提交、打 tag 并推送；
# 推送 tag 后 GitHub Actions 会构建 Intel / Apple Silicon 两个安装包并发布 Release。
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:-}"
PLIST="Resources/Info.plist"
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "用法：./scripts/release.sh <x.y.z>（当前版本 $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")）" >&2
  exit 1
fi

TAG="v$VERSION"
CURRENT=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")
BUILD=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PLIST")
DATE=$(date +%F)

if [ -n "$(git status --porcelain)" ]; then
  echo "工作区不干净，请先提交或暂存改动。" >&2
  git status --short >&2
  exit 1
fi
if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
  echo "标签 $TAG 已存在。" >&2
  exit 1
fi

python3 - "$VERSION" "$DATE" <<'PY'
import re
import sys

version, date = sys.argv[1], sys.argv[2]
path = "CHANGELOG.md"
text = open(path, encoding="utf-8").read()
match = re.search(r"^## \[Unreleased\]\s*\n(.*?)(?=^## \[|\Z)", text, flags=re.S | re.M)
if not match or not match.group(1).strip():
    sys.exit("CHANGELOG.md 的 [Unreleased] 段落为空，请先写入本版本改动。")
body = match.group(1).strip("\n")
replacement = f"## [Unreleased]\n\n## [{version}] - {date}\n\n{body}\n\n"
text = (text[:match.start()] + replacement + text[match.end():]).rstrip("\n") + "\n"
open(path, "w", encoding="utf-8").write(text)
PY

if [ "$VERSION" != "$CURRENT" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$PLIST"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $((BUILD + 1))" "$PLIST"
fi

git add CHANGELOG.md "$PLIST"
git commit -m "release: $TAG"
git tag "$TAG"
git push origin HEAD
git push origin "$TAG"

echo "已推送 $TAG，GitHub Actions 正在构建双架构安装包并发布 Release："
echo "  https://github.com/LeoonLiang/BlueMate/actions"
