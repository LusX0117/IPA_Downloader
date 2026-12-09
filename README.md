# IPA Downloader — macOS 原生版

本仓库是 [kda2495/IPA_Downloader](https://github.com/kda2495/IPA_Downloader) 的 fork（二次开发）。

> 上游 README：[Русский](README.md) ｜ [English](README_EN.md)
> 本页仅说明 fork 中新增的 macOS 原生应用；PowerShell 脚本的完整文档请看上游 README。
上游是跨平台 PowerShell 脚本；本仓库在其基础上新增了一个**不依赖 PowerShell 的原生 macOS 应用**（SwiftUI + Swift 6），
原有的 PowerShell 脚本、启动器和内置二进制均保持可用。

## 功能

原生应用（`IPAMacApp/`）：

- Apple 账号登录 / 登出，口令可选存入本机钥匙串
- 搜索 App Store 应用，或直接输入 App Store 链接 / App ID（多个用逗号分隔）
- 查看应用历史版本（版本号、最低 iOS、发布日期），可下载指定版本或最新版
- 下载队列串行执行，带百分比进度条、实时速度显示，可取消
- 下载完成后自动读取 IPA 元数据并按规则重命名，弹出完成提示
- 本地 IPA 管理：AirDrop 分享、系统分享面板、Finder 定位、删除
- 系统代理自动透传，运行日志可复制

## 目录结构

```
IPAMacApp/                     原生 macOS 应用（SwiftUI）
  Sources/IPAMacApp/
    App/                       应用状态，按职责拆分
    Models/                    数据模型
    Services/                  ipatool 封装、进程执行、IPA 读取、钥匙串、代理
    Support/                   格式化工具
    Views/                     界面
  build_app.sh                 构建并打包 .app
IPA_Downloader.ps1             上游 PowerShell 脚本（未改动）
MainApp/                       内置二进制（ipatool-cpp、libimobiledevice 等，未改动）
Start_IPA_Downloader_*.{sh,bat,command}   上游启动器（未改动）
Files/AppsList.txt             本地应用清单
```

## 构建

需要 macOS 13+、Xcode（Swift 6）与 Apple Silicon。

```bash
cd IPAMacApp
./build_app.sh
```

产物为仓库根目录下的 `IPA Downloader.app`（ad-hoc 签名，可直接双击运行）。
脚本会从 `MainApp/macOS_arm64/` 复制 ipatool 二进制、从 `Files/AppsList.txt` 复制应用清单到应用包内。

调试时若想使用仓库外的引擎，可设置环境变量：

```bash
IPATOOL_PATH=/path/to/ipatool-cpp ./build_app.sh
```

## 自动构建与发布

仓库内置 GitHub Actions 工作流 `.github/workflows/release.yml`，在 Apple Silicon runner 上完成构建、ad-hoc 签名、打包 DMG、上传构建产物并发布到 Releases。

**发布方式一：推送标签（推荐）**

```bash
git tag v1.0.1
git push origin v1.0.1
```

标签支持 `v1.0.1` 或 `1.0.1` 两种写法。推送后自动触发，生成的 `IPA-Downloader-1.0.1.dmg` 会直接发布为正式 Release。

**发布方式二：手动触发**

在仓库 Actions 页面选择 Release 工作流，填入版本号后运行。产物会发布为**草稿 Release**，确认后再手动发布。

如果同名 Release 已存在，工作流会覆盖更新其中的 DMG，不会因为重复运行而失败。工作流同时会上传 DMG 作为 Actions 构建产物，可在页面直接下载。

**本地打包 DMG**

```bash
./IPAMacApp/build_app.sh
./IPAMacApp/make_dmg.sh 1.0.0    # 版本号省略时取 Info.plist
```

## 使用 PowerShell 脚本

原脚本用法见上游 README，需要先安装 PowerShell：

```bash
./Start_IPA_Downloader_macOS.command
```

## 已知限制

- 内置 ipatool 为 arm64 版本，**仅支持 Apple Silicon**；Intel Mac 请使用 PowerShell 脚本。
- 应用为 ad-hoc 签名、未公证，分发给其他用户需自行完成 Developer ID 签名与公证。
- 下载进度条的参考总量来自 App Store 上架的当前版本大小，下载历史版本时百分比可能存在偏差，因此进度上限锁定在 99%，完成时直接置为 100%。
- AirDrop 传输的 IPA 能否在 iOS 设备上直接安装，取决于 iOS 版本与签名方式。
- 账号凭据由 ipatool 以机器绑定方式加密存放在 `~/.ipatool`，**无法跨机器迁移**，换机需重新登录。

## 授权

MIT，见 [LICENSE](LICENSE)。

本项目是 [kda2495/IPA_Downloader](https://github.com/kda2495/IPA_Downloader) 的衍生作品。
内置的第三方组件：

- [ipatool-cpp](https://github.com/Sorvigolova/ipatool) — MIT
- [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice) / [libplist](https://github.com/libimobiledevice/libplist) — LGPL-2.1
