#!/bin/zsh
set -e

PROJECT_DIR="${0:A:h}"
ROOT_DIR="${PROJECT_DIR:h}"
APP_NAME="IPA Downloader"
APP_BUNDLE="${ROOT_DIR}/${APP_NAME}.app"
IPATOOL_SRC="${ROOT_DIR}/MainApp/macOS_arm64/ipatool-cpp-1.3.7-macOS-arm64"
APPS_LIST_SRC="${ROOT_DIR}/Files/AppsList.txt"

echo "==> Building SwiftUI app"
# 本机开发时 SwiftPM 沙箱可能与系统沙箱冲突，可用 SWIFT_BUILD_FLAGS=--disable-sandbox 绕过。
swift build ${SWIFT_BUILD_FLAGS:-} --package-path "$PROJECT_DIR" -c release

echo "==> Assembling ${APP_NAME}.app"
rm -rf "$APP_BUNDLE"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"
cp "${PROJECT_DIR}/.build/release/IPAMacApp" "${APP_BUNDLE}/Contents/MacOS/IPAMacApp"
cp "${PROJECT_DIR}/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"
cp "${PROJECT_DIR}/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
cp "$IPATOOL_SRC" "${APP_BUNDLE}/Contents/Resources/ipatool-cpp-arm64"
cp "$APPS_LIST_SRC" "${APP_BUNDLE}/Contents/Resources/AppsList.txt"
chmod +x "${APP_BUNDLE}/Contents/MacOS/IPAMacApp" "${APP_BUNDLE}/Contents/Resources/ipatool-cpp-arm64"

echo "==> Signing app (ad-hoc)"
# 先签嵌套的下载引擎，再签外层应用；--deep 对嵌套二进制不可靠。
codesign --force --sign - "${APP_BUNDLE}/Contents/Resources/ipatool-cpp-arm64"
codesign --force --sign - "$APP_BUNDLE"

echo "==> Done: ${APP_BUNDLE}"
