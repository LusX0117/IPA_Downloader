$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$appDir = Split-Path -Parent $scriptDir
$rootDir = Split-Path -Parent $appDir

$version = if ($env:VERSION) { $env:VERSION } else { '1.0.0' }

& (Join-Path $scriptDir 'prepare_assets.ps1')

Push-Location $appDir
try {
  flutter pub get
  flutter build windows --release
} finally {
  Pop-Location
}

$releaseDir = Join-Path $appDir 'build/windows/x64/runner/Release'
$zipPath = Join-Path $rootDir 'IPA-Downloader-Windows-x64.zip'
if (Test-Path $zipPath) {
  Remove-Item $zipPath -Force
}
Compress-Archive -Path (Join-Path $releaseDir '*') -DestinationPath $zipPath -CompressionLevel Optimal

Write-Host "==> 完成：$zipPath"
