# IPA Downloader — Flutter 桌面版

本仓库是 [kda2495/IPA_Downloader](https://github.com/kda2495/IPA_Downloader) 的 fork（二次开发）。

> 上游 README：[Русский](README.md) ｜ [English](README_EN.md)
> 本页说明本仓库新增的 Flutter 桌面应用；PowerShell 脚本的完整文档请看上游 README。

> **⚠️ 声明：本项目仅供娱乐与学习使用。**
>
> - 代码**全部由 AI 生成**，主要使用 **Hy4Flash** 与 **MiniMax M4**，没有经过系统的人工代码审查。
> - 项目不提供任何形式的可用性、稳定性或安全性保证，请勿用于商业或生产环境。
> - 请自行承担使用风险；下载、分发 App 的行为需遵守 Apple 的服务条款及当地法律法规。
> - 请仅用自己拥有或有权访问的 Apple 账号操作，不要用他人的账号或购买凭证。

仓库提供两种桌面应用，均复用内置的 `ipatool-cpp` 下载引擎：

- **Flutter 版**（`FlutterApp/`）：一套代码支持 **macOS 与 Windows**，支持浅色 / 深色 / 跟随系统主题。
- **SwiftUI 原生版**（`IPAMacApp/`）：仅 macOS，原生 AppKit 实现。

两者使用同一套图标。原有的 PowerShell 脚本、启动器和内置二进制均保持可用。

## 功能

- Apple 账号登录 / 登出，口令可选存入本机凭据存储
- 搜索 App Store 应用，或直接输入 App Store 链接 / App ID（多个用逗号分隔）
- 查看应用历史版本（版本号、最低 iOS、发布日期），可下载指定版本或最新版
- 下载队列串行执行，带百分比进度条、实时速度显示，可取消
- 下载完成后自动读取 IPA 元数据并按规则重命名，弹出完成提示
- 本地 IPA 管理：macOS 使用系统分享面板（含 AirDrop），Windows 使用打开文件 / 复制路径 / 在资源管理器中定位；均可删除
- 浅色 / 深色 / 跟随系统三种主题，设置即时生效并持久化
- 系统代理自动透传，运行日志可复制
- macOS 产出 DMG（Flutter 版与 SwiftUI 原生版各一份），Windows 产出便携压缩包

## 目录结构

```
FlutterApp/                    Flutter 桌面应用（macOS + Windows）
  lib/
    models/                   数据模型
    services/                 ipatool 封装、进程执行、IPA 读取、凭据、代理、平台操作
    state/                    全局状态与下载队列
    views/                    界面
  scripts/                    资源准备、图标安装与双平台构建脚本
  assets/AppsList.txt         本地应用清单（构建时从 Files/ 复制）
  assets/engine/              构建时复制的 ipatool 与依赖库（不入库）
  assets/icon/                应用图标（PNG / icns / ico，构建时安装到原生工程）
IPAMacApp/                     SwiftUI 原生版（macOS，参与发布）
IPA_Downloader.ps1             上游 PowerShell 脚本（未改动）
MainApp/                       内置二进制（ipatool-cpp、libimobiledevice 等，未改动）
Start_IPA_Downloader_*.{sh,bat,command}   上游启动器（未改动）
Files/AppsList.txt             本地应用清单
```

## 本地构建

需要 Flutter SDK（Dart 3.4+）、macOS 13+ / Xcode（构建 macOS 版）或 Windows 10+（构建 Windows 版）。

构建脚本会自动从 `MainApp/` 复制对应平台的 ipatool 与依赖库到 `FlutterApp/assets/engine/`，并在原生目录缺失时执行 `flutter create --platforms=macos,windows` 生成 Runner 工程。

**macOS：**

```bash
VERSION=1.0.0 BUILD_NUMBER=1 ./FlutterApp/scripts/build_macos.sh
```

产物为仓库根目录下的 `IPA-Downloader-1.0.0.dmg`。

**Windows（PowerShell）：**

```powershell
$env:VERSION = "1.0.0"
.\FlutterApp\scripts\build_windows.ps1
```

产物为仓库根目录下的 `IPA-Downloader-Windows-x64.zip`。

调试时若想使用仓库外的引擎，可设置环境变量 `IPATOOL_PATH` 指向可执行文件，应用会跳过内置引擎复制逻辑。

## 自动构建与发布

仓库内置 GitHub Actions 工作流 `.github/workflows/release.yml`，推送版本标签后会并行构建三个产物：Flutter macOS DMG、Flutter Windows 压缩包、SwiftUI 原生版 DMG，汇总发布到同一个 Release。

**发布方式一：推送标签（推荐）**

```bash
git tag v1.0.1
git push origin v1.0.1
```

标签支持 `v1.0.1` 或 `1.0.1` 两种写法。推送后自动触发，Release 中会同时包含：

- `IPA-Downloader-1.0.1.dmg`（Flutter 版，macOS）
- `IPA-Downloader-Native-1.0.1.dmg`（SwiftUI 原生版，macOS）
- `IPA-Downloader-Windows-x64.zip`

**发布方式二：手动触发**

在仓库 Actions 页面选择 Release 工作流，填入版本号后运行。产物会发布为**草稿 Release**，确认后再手动发布。

如果同名 Release 已存在，工作流会覆盖更新其中的附件，不会因为重复运行而失败。

## 使用 PowerShell 脚本

原脚本用法见上游 README。

```bash
./Start_IPA_Downloader_macOS.command
```

## 已知限制

- macOS DMG 为 Apple Silicon（arm64）版本；Windows 压缩包为 x64 版本。
- 应用均为 ad-hoc 签名 / 未签名，分发给其他用户需自行完成代码签名；Windows 版可能触发 SmartScreen 提示。
- 下载进度的参考总量来自 App Store 上架的当前版本大小，下载历史版本时百分比可能存在偏差，因此进度上限锁定在 99%，完成时直接置为 100%。
- 系统分享能力取决于平台；macOS 可通过系统分享面板选择 AirDrop，Windows 无 AirDrop，改为打开文件 / 复制路径 / 在资源管理器中定位。
- 账号凭据由 ipatool 以机器绑定方式加密存放，**无法跨机器迁移**，换机需重新登录。

## 开发说明

- 这是**一个娱乐性质的项目**，目的只是验证「让 AI 从零写一个跨平台桌面应用」能做到什么程度。
- 仓库中的 Flutter 版、SwiftUI 原生版、构建脚本与 GitHub Actions 工作流，**均由 AI 生成**。
- 主要使用的模型：**Hy4Flash**、**MiniMax M4**。
- 由于没有人工逐行审查，代码风格、错误处理、边界条件都可能存在明显缺陷。发现问题欢迎提 Issue，但不保证修复。
- 不建议把这个项目当作工程实践参考，也不建议在其基础上做严肃的二次开发。

## 授权

MIT，见 [LICENSE](LICENSE)。

本项目是 [kda2495/IPA_Downloader](https://github.com/kda2495/IPA_Downloader) 的衍生作品。
内置的第三方组件：

- [ipatool-cpp](https://github.com/Sorvigolova/ipatool) — MIT
- [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice) / [libplist](https://github.com/libimobiledevice/libplist) — LGPL-2.1
