#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$APP_DIR/.." && pwd)"

mkdir -p "$APP_DIR/assets/engine/macos" "$APP_DIR/assets/engine/windows"

cp "$ROOT_DIR/MainApp/macOS_arm64/ipatool-cpp-1.3.7-macOS-arm64" \
   "$APP_DIR/assets/engine/macos/ipatool-cpp-arm64"
cp "$ROOT_DIR/MainApp/macOS_arm64/libimobiledevice-1.0.6.dylib" \
   "$APP_DIR/assets/engine/macos/libimobiledevice-1.0.6.dylib"
cp "$ROOT_DIR/MainApp/macOS_arm64/libplist-2.0.12.dylib" \
   "$APP_DIR/assets/engine/macos/libplist-2.0.12.dylib"

cp "$ROOT_DIR/MainApp/windows_amd64/ipatool-cpp-1.3.7-windows-amd64.exe" \
   "$APP_DIR/assets/engine/windows/ipatool-cpp-1.3.7-windows-amd64.exe"
cp "$ROOT_DIR/MainApp/windows_amd64/libimobiledevice-1.0.dll" \
   "$APP_DIR/assets/engine/windows/libimobiledevice-1.0.dll"
cp "$ROOT_DIR/MainApp/windows_amd64/libplist-2.0.dll" \
   "$APP_DIR/assets/engine/windows/libplist-2.0.dll"

cp "$ROOT_DIR/Files/AppsList.txt" "$APP_DIR/assets/AppsList.txt"

if [[ ! -d "$APP_DIR/macos" || ! -d "$APP_DIR/windows" ]]; then
  echo "==> 生成 Flutter 原生平台目录"
  flutter create --platforms=macos,windows --project-name ipa_downloader "$APP_DIR"
fi

"$SCRIPT_DIR/install_icons.sh"
