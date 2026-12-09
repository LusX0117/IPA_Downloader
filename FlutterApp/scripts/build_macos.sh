#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$APP_DIR/.." && pwd)"

VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"

"$SCRIPT_DIR/prepare_assets.sh"

cd "$APP_DIR"
flutter pub get
flutter build macos --release

SRC_APP="$APP_DIR/build/macos/Build/Products/Release/ipa_downloader.app"
OUT_APP="$ROOT_DIR/IPA Downloader.app"
rm -rf "$OUT_APP"
cp -R "$SRC_APP" "$OUT_APP"

PLIST="$OUT_APP/Contents/Info.plist"
# Flutter 生成的 Info.plist 不一定包含全部这些键；存在则 Set，不存在则 Add。
set_plist_string() {
  local key="$1"
  local value="$2"
  if /usr/libexec/PlistBuddy -c "Print :$key" "$PLIST" >/dev/null 2>&1; then
    /usr/libexec/PlistBuddy -c "Set :$key \"$value\"" "$PLIST"
  else
    /usr/libexec/PlistBuddy -c "Add :$key string \"$value\"" "$PLIST"
  fi
}
set_plist_string "CFBundleName" "IPA Downloader"
set_plist_string "CFBundleDisplayName" "IPA Downloader"
set_plist_string "CFBundleShortVersionString" "$VERSION"
set_plist_string "CFBundleVersion" "$BUILD_NUMBER"

echo "==> Ad-hoc 签名应用"
codesign --force --deep --sign - "$OUT_APP"

"$ROOT_DIR/IPAMacApp/make_dmg.sh" "$VERSION"
