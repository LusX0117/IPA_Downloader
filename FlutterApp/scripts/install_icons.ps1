# 在 flutter create 生成原生目录后，把新图标安装到 Windows Runner。
$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$appDir = Split-Path -Parent $scriptDir
$iconDir = Join-Path $appDir 'assets\icon'
$windowsDir = Join-Path $appDir 'windows'

if (-not (Test-Path $windowsDir)) {
  Write-Host '跳过 Windows 图标安装：未找到 windows/ 原生目录'
  exit 0
}

$resourcesDir = Join-Path $windowsDir 'runner\resources'
New-Item -ItemType Directory -Force -Path $resourcesDir | Out-Null
Copy-Item -Path (Join-Path $iconDir 'AppIcon.ico') `
          -Destination (Join-Path $resourcesDir 'app_icon.ico') -Force

Write-Host '==> Windows 图标已安装：app_icon.ico'
