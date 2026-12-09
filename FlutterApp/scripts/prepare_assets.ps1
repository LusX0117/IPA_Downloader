$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$appDir = Split-Path -Parent $scriptDir
$rootDir = Split-Path -Parent $appDir

New-Item -ItemType Directory -Force -Path (Join-Path $appDir 'assets/engine/macos') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $appDir 'assets/engine/windows') | Out-Null

Copy-Item (Join-Path $rootDir 'MainApp/macOS_arm64/ipatool-cpp-1.3.7-macOS-arm64') (Join-Path $appDir 'assets/engine/macos/ipatool-cpp-arm64') -Force
Copy-Item (Join-Path $rootDir 'MainApp/macOS_arm64/libimobiledevice-1.0.6.dylib') (Join-Path $appDir 'assets/engine/macos/libimobiledevice-1.0.6.dylib') -Force
Copy-Item (Join-Path $rootDir 'MainApp/macOS_arm64/libplist-2.0.12.dylib') (Join-Path $appDir 'assets/engine/macos/libplist-2.0.12.dylib') -Force

Copy-Item (Join-Path $rootDir 'MainApp/windows_amd64/ipatool-cpp-1.3.7-windows-amd64.exe') (Join-Path $appDir 'assets/engine/windows/ipatool-cpp-1.3.7-windows-amd64.exe') -Force
Copy-Item (Join-Path $rootDir 'MainApp/windows_amd64/libimobiledevice-1.0.dll') (Join-Path $appDir 'assets/engine/windows/libimobiledevice-1.0.dll') -Force
Copy-Item (Join-Path $rootDir 'MainApp/windows_amd64/libplist-2.0.dll') (Join-Path $appDir 'assets/engine/windows/libplist-2.0.dll') -Force

Copy-Item (Join-Path $rootDir 'Files/AppsList.txt') (Join-Path $appDir 'assets/AppsList.txt') -Force

if (-not (Test-Path (Join-Path $appDir 'macos')) -or -not (Test-Path (Join-Path $appDir 'windows'))) {
  Write-Host '==> 生成 Flutter 原生平台目录'
  flutter create --platforms=macos,windows --project-name ipa_downloader $appDir
}

& (Join-Path $scriptDir 'install_icons.ps1')
