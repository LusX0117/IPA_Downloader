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
/usr/libexec/PlistBuddy -c "Set :CFBundleName IPA Downloader" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName IPA Downloader" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$PLIST"

echo "==> Ad-hoc 签名应用"
codesign --force --deep --sign - "$OUT_APP"

"$ROOT_DIR/IPAMacApp/make_dmg.sh" "$VERSION"
