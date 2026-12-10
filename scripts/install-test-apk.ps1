# SPDX-License-Identifier: GPL-3.0-or-later
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Apk,
    [Parameter(Mandatory)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$Sha256,
    [string]$BuildTools
)
$ErrorActionPreference = 'Stop'
$path = (Resolve-Path -LiteralPath $Apk).Path
if ((Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash -ne $Sha256) { throw 'APK SHA-256 mismatch.' }
if (!$BuildTools) {
    $sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
    $BuildTools = Join-Path $sdk 'build-tools\36.0.0'
}
$aapt = Join-Path $BuildTools 'aapt2.exe'
$signer = Join-Path $BuildTools 'apksigner.bat'
if (!(Test-Path $aapt) -or !(Test-Path $signer)) { throw 'Android SDK Build Tools required. Set -BuildTools to their directory.' }
$details = & $aapt dump badging $path
if ($LASTEXITCODE -ne 0 -or !($details -cmatch "^package: name='dev\.cadra\.gt6' ")) { throw 'Unexpected Android package.' }
$signatures = & $signer verify --verbose --print-certs $path
$pin = '7323579d7375461df581c96c7e293438aec89ea9d81dfb32b061b47857b616f8'
if ($LASTEXITCODE -ne 0 -or @($signatures -match '^Signer #\d+ certificate SHA-256 digest:').Count -ne 1 -or !($signatures -match "^Signer #1 certificate SHA-256 digest: $pin$")) { throw 'Unexpected or invalid test signature.' }
$adb = (Get-Command adb -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (!$adb -and (Test-Path .\adb.exe)) { $adb = (Resolve-Path .\adb.exe).Path }
if (!$adb) { throw 'Android Platform Tools required.' }
$state = & $adb get-state
if ($LASTEXITCODE -ne 0 -or $state -ne 'device') { throw 'Connect one authorized device or set ANDROID_SERIAL.' }
if ((Read-Host 'Install this verified Cadra GT6 test APK? [y/N]') -ne 'y') { return }
& $adb install -r $path
if ($LASTEXITCODE -ne 0) { throw 'Android refused the installation. Keep the current apps and data.' }
