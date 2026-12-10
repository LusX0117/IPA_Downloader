#!/bin/bash
# 仅 Windows 版使用；macOS 版由 IPAMacApp 原生工程单独准备资源。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$APP_DIR/.." && pwd)"

mkdir -p "$APP_DIR/assets/engine/windows"

cp "$ROOT_DIR/MainApp/windows_amd64/ipatool-cpp-1.3.7-windows-amd64.exe" \
   "$APP_DIR/assets/engine/windows/ipatool-cpp-1.3.7-windows-amd64.exe"
cp "$ROOT_DIR/MainApp/windows_amd64/libimobiledevice-1.0.dll" \
   "$APP_DIR/assets/engine/windows/libimobiledevice-1.0.dll"
cp "$ROOT_DIR/MainApp/windows_amd64/libplist-2.0.dll" \
   "$APP_DIR/assets/engine/windows/libplist-2.0.dll"

cp "$ROOT_DIR/Files/AppsList.txt" "$APP_DIR/assets/AppsList.txt"

if [[ ! -d "$APP_DIR/windows" ]]; then
  echo "==> 生成 Flutter Windows 原生目录"
  flutter create --platforms=windows --project-name ipa_downloader "$APP_DIR"
fi
