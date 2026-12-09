# IPA Downloader — Flutter 桌面版

本仓库是 [kda2495/IPA_Downloader](https://github.com/kda2495/IPA_Downloader) 的 fork（二次开发）。

> 上游 README：[Русский](README.md) ｜ [English](README_EN.md)
> 本页说明本仓库新增的 Flutter 桌面应用；PowerShell 脚本的完整文档请看上游 README。

Flutter 桌面应用（`FlutterApp/`）同时支持 **macOS 与 Windows**，复用仓库内置的 `ipatool-cpp` 下载引擎。原有的 PowerShell 脚本、启动器和内置二进制均保持可用；旧的 SwiftUI 实现保留在 `IPAMacApp/` 作为参考。

## 功能

- Apple 账号登录 / 登出，口令可选存入本机凭据存储
- 搜索 App Store 应用，或直接输入 App Store 链接 / App ID（多个用逗号分隔）
- 查看应用历史版本（版本号、最低 iOS、发布日期），可下载指定版本或最新版
- 下载队列串行执行，带百分比进度条、实时速度显示，可取消
- 下载完成后自动读取 IPA 元数据并按规则重命名，弹出完成提示
- 本地 IPA 管理：系统分享、打开目录 / 在文件管理器中定位、删除
- 系统代理自动透传，运行日志可复制
- macOS 产出 DMG，Windows 产出便携压缩包

## 目录结构

```
FlutterApp/                    Flutter 桌面应用（macOS + Windows）
  lib/
    models/                   数据模型
    services/                 ipatool 封装、进程执行、IPA 读取、凭据、代理、平台操作
    state/                    全局状态与下载队列
    views/                    界面
  scripts/                    资源准备与双平台构建脚本
  assets/AppsList.txt         本地应用清单（构建时从 Files/ 复制）
  assets/engine/              构建时复制的 ipatool 与依赖库（不入库）
IPAMacApp/                     旧版 SwiftUI 实现（保留作参考）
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

仓库内置 GitHub Actions 工作流 `.github/workflows/release.yml`，推送版本标签后会并行构建 macOS DMG 与 Windows 压缩包，上传为 Actions 产物，并发布到同一个 Release。

**发布方式一：推送标签（推荐）**

```bash
git tag v1.0.1
git push origin v1.0.1
```

标签支持 `v1.0.1` 或 `1.0.1` 两种写法。推送后自动触发，Release 中会同时包含：

- `IPA-Downloader-1.0.1.dmg`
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
- 系统分享能力取决于平台；macOS 可通过系统分享面板选择 AirDrop。
- 账号凭据由 ipatool 以机器绑定方式加密存放，**无法跨机器迁移**，换机需重新登录。

## 授权

MIT，见 [LICENSE](LICENSE)。

本项目是 [kda2495/IPA_Downloader](https://github.com/kda2495/IPA_Downloader) 的衍生作品。
内置的第三方组件：

- [ipatool-cpp](https://github.com/Sorvigolova/ipatool) — MIT
- [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice) / [libplist](https://github.com/libimobiledevice/libplist) — LGPL-2.1
