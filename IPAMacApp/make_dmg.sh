#!/bin/zsh
# 把已构建好的 .app 打包成 DMG。
# 用法：./make_dmg.sh [版本号]
#   版本号省略时取 Info.plist 的 CFBundleShortVersionString。
set -e

PROJECT_DIR="${0:A:h}"
ROOT_DIR="${PROJECT_DIR:h}"
APP_NAME="IPA Downloader"
APP_BUNDLE="${ROOT_DIR}/${APP_NAME}.app"

VERSION="${1:-}"
if [[ -z "$VERSION" ]]; then
    VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "${PROJECT_DIR}/Info.plist")
fi
VERSION="${VERSION#v}"

if [[ ! -d "$APP_BUNDLE" ]]; then
    echo "错误：未找到 ${APP_BUNDLE}，请先运行 ./build_app.sh" >&2
    exit 1
fi

DMG_NAME="IPA-Downloader-${VERSION}.dmg"
DMG_PATH="${ROOT_DIR}/${DMG_NAME}"
STAGING_DIR=$(mktemp -d)
trap 'rm -rf "$STAGING_DIR"' EXIT

echo "==> 准备 DMG 内容"
cp -R "$APP_BUNDLE" "${STAGING_DIR}/${APP_NAME}.app"
ln -s /Applications "${STAGING_DIR}/Applications"

echo "==> 生成 ${DMG_NAME}"
rm -f "$DMG_PATH"
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH" >/dev/null

echo "==> 完成：${DMG_PATH}"
echo "DMG_PATH=${DMG_PATH}"
