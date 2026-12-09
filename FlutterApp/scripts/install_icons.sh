#!/bin/bash
# 在 flutter create 生成原生目录后，把新图标安装到 macOS Runner。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ICON_DIR="$APP_DIR/assets/icon"
ASSET_CATALOG="$APP_DIR/macos/Runner/Assets.xcassets/AppIcon.appiconset"

if [[ ! -d "$APP_DIR/macos" ]]; then
  echo "跳过 macOS 图标安装：未找到 macos/ 原生目录"
  exit 0
fi

mkdir -p "$ASSET_CATALOG"

# 复制各尺寸 PNG（flutter 默认命名 app_icon_<size>.png）
for size in 16 32 64 128 256 512 1024; do
  cp "$ICON_DIR/macos/app_icon_${size}.png" "$ASSET_CATALOG/app_icon_${size}.png"
done

# 写入与文件一一对应的 Contents.json
cat > "$ASSET_CATALOG/Contents.json" <<'JSON'
{
  "images": [
    { "filename": "app_icon_16.png", "idiom": "mac", "scale": "1x", "size": "16x16" },
    { "filename": "app_icon_32.png", "idiom": "mac", "scale": "2x", "size": "16x16" },
    { "filename": "app_icon_32.png", "idiom": "mac", "scale": "1x", "size": "32x32" },
    { "filename": "app_icon_64.png", "idiom": "mac", "scale": "2x", "size": "32x32" },
    { "filename": "app_icon_128.png", "idiom": "mac", "scale": "1x", "size": "128x128" },
    { "filename": "app_icon_256.png", "idiom": "mac", "scale": "2x", "size": "128x128" },
    { "filename": "app_icon_256.png", "idiom": "mac", "scale": "1x", "size": "256x256" },
    { "filename": "app_icon_512.png", "idiom": "mac", "scale": "2x", "size": "256x256" },
    { "filename": "app_icon_512.png", "idiom": "mac", "scale": "1x", "size": "512x512" },
    { "filename": "app_icon_1024.png", "idiom": "mac", "scale": "2x", "size": "512x512" }
  ],
  "info": { "author": "xcode", "version": 1 }
}
JSON

echo "==> macOS 图标已安装：$(ls "$ASSET_CATALOG"/*.png | wc -l | tr -d ' ') 个尺寸"
