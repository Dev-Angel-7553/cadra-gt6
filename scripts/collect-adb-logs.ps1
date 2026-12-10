# SPDX-License-Identifier: GPL-3.0-or-later
# Windows PowerShell 5.1+. Only local files. Output is UTF-8 JSON in a ZIP.
[CmdletBinding()]
param(
    [ValidateSet('dev.idroid.panel','dev.cadra.gt6')][string]$Package = 'dev.idroid.panel',
    [ValidateRange(0,120)][int]$SampleSeconds = 0,
    [ValidateSet('home','settings','idle')][string]$Scenario = 'home'
)
$ErrorActionPreference = 'Stop'
$adb = (Get-Command adb -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (!$adb -and (Test-Path .\adb.exe)) { $adb = (Resolve-Path .\adb.exe).Path }
if (!$adb) { throw 'Install Android Platform Tools and run from its directory, or add adb to PATH.' }
function Read-Adb([string[]]$Command) {
    # Legacy Windows PowerShell turns native stderr into an ErrorRecord.
    $ErrorActionPreference = 'Continue'
    $lines = & $adb @Command 2>$null
    if ($LASTEXITCODE -eq 0) { return $lines }
}
if ((Read-Adb @('get-state')) -ne 'device') { throw 'Connect and authorize one device. For multiple devices set ANDROID_SERIAL.' }
if (!((Read-Adb @('shell','pm','path',$Package)) -match '^package:')) { throw "Package is missing: $Package" }

$r = [ordered]@{ schema = 1; utc = [datetime]::UtcNow.ToString('o'); package = $Package; scenario = $Scenario }
$props = [ordered]@{}
foreach ($key in 'ro.product.model','ro.product.device','ro.soc.model','ro.build.display.id','ro.build.version.release','ro.build.version.sdk','ro.build.version.security_patch') {
    $props[$key] = Read-Adb @('shell','getprop',$key)
}
$r.device = $props
$r.kernel = Read-Adb @('shell','uname','-mr')
$r.memory = @(Read-Adb @('shell','cat','/proc/meminfo') | Where-Object { $_ -match '^Mem(Total|Available):' })
$r.appVersion = @(Read-Adb @('shell','dumpsys','package',$Package) | Select-String '^\s*version(Name|Code)=' | ForEach-Object { $_.Line.Trim() })
$r.screen = @(Read-Adb @('shell','wm','size'))
$r.phantomMonitor = Read-Adb @('shell','settings','get','global','settings_enable_monitor_phantom_procs')
$r.phantomFlag = Read-Adb @('shell','getprop','persist.sys.fflag.override.settings_enable_monitor_phantom_procs')
$r.phantomLimit = Read-Adb @('shell','device_config','get','activity_manager','max_phantom_processes')
$r.background = @(Read-Adb @('shell','cmd','appops','get',$Package,'RUN_ANY_IN_BACKGROUND'))
$r.peakRefreshSetting = Read-Adb @('shell','settings','get','system','peak_refresh_rate')
$r.batteryTempTenthsC = $null
foreach ($line in (Read-Adb @('shell','dumpsys','battery'))) {
    if ($line -match '^\s*temperature:\s*(-?\d+)') { $r.batteryTempTenthsC = [int]$Matches[1] }
}
$r.androidAppMemory = @(Read-Adb @('shell','dumpsys','meminfo',$Package) | Where-Object { $_ -match '^\s*TOTAL (PSS|RSS):' })
$r.vulkan = @()
try {
    $json = (Read-Adb @('shell','cmd','gpu','vkjson')) -join "`n" | ConvertFrom-Json
    $devices = if ($json.devices) { $json.devices } else { $json }
    foreach ($device in $devices) {
        $p = $device.properties
        if (!$p.deviceName) { continue }
        $r.vulkan += [ordered]@{ name=$p.deviceName; apiVersion=$p.apiVersion; driverVersion=$p.driverVersion;
            vendorID=$p.vendorID; extensions=@($device.extensions | ForEach-Object { $_.extensionName } | Where-Object { $_ -match '^VK_[a-zA-Z0-9_]+$' } | Sort-Object -Unique) }
    }
} catch { Write-Host 'Vulkan JSON unavailable on this firmware.' }
# Read bounded samples, emit only known tokens and counts. A saved host log can be from an earlier boot.
$hostLines = @(Read-Adb @('shell','run-as',$Package,'tail','-n','300','files/gpu-host.log'))
$guestLines = @(Read-Adb @('shell','run-as',$Package,'tail','-n','300','files/ikernel.log'))
# Only report sizes for the three known cache members. Never enumerate the guest filesystem.
$r.firmwareCacheBytes = [ordered]@{}
foreach ($member in 'DeviceTree.d27ap.im4p','141-09773-235.dmg.aea','141-10327-223.dmg.aea') {
    $value = Read-Adb @('shell','run-as',$Package,'stat','-c','%s',"files/firmware/$member")
    $r.firmwareCacheBytes[$member] = if ($value -match '^\d+$') { [long]$value } else { $null }
}
$r.hostLogSampleAvailable = $hostLines.Count -gt 0
$r.guestLogSampleAvailable = $guestLines.Count -gt 0
$r.gpuHostActiveClientsInSample = @($hostLines | Where-Object { $_ -match 'calls: (backboardd|SpringBoard):' }).Count
$r.gpuFailureTokensInSample = @(($hostLines + $guestLines) | Select-String -AllMatches 'VK_ERROR_[A-Z_]+|VK_EXT_[A-Za-z0-9_]+|Metal failed to build render pipeline|the GPU.s host at .*? is gone' | ForEach-Object { $_.Matches } | ForEach-Object { $_.Value -replace 'the GPU.s host at .*? is gone','host disconnected' } | Sort-Object -Unique)
$r.guestSwapWindows = @($guestLines | ForEach-Object {
    if ($_ -match 'frames: (\d+) swaps in (\d+) ms') { [ordered]@{ swaps=[long]$Matches[1]; ms=[long]$Matches[2] } }
})
# Only retain recognized startup messages from the current Android app PID.
$appPid = (Read-Adb @('shell','pidof',$Package) | Select-Object -First 1)
$r.lastBackendMessage = 'unknown'
if ($appPid -match '^\d+$') {
    foreach ($line in (Read-Adb @('logcat','-d', "--pid=$appPid",'-s','iDroid:I'))) {
        if ($line -match 'drawing on the CPU') { $r.lastBackendMessage = 'CPU fallback' }
        elseif ($line -match "the GPU's host is up") { $r.lastBackendMessage = 'GPU host started' }
    }
}
$r.surface = $null
if ($SampleSeconds -gt 0) {
    $label = if ($Package -eq 'dev.idroid.panel') { 'iDroid panel' } else { 'Cadra GT6 panel' }
    $layers = @(Read-Adb @('shell','dumpsys','SurfaceFlinger','--list') | Where-Object { $_ -match "^$label#\d+$" })
    if ($layers.Count -eq 1) {
        $layer = $layers[0]
        function Read-Latency {
            $rows = @(Read-Adb @('shell',"dumpsys SurfaceFlinger --latency '$layer'"))
            foreach ($row in $rows) {
                if ($row -match '^\s*\d+\s+(\d+)\s+\d+\s*$') {
                    $stamp = [long]$Matches[1]
                    if ($stamp -gt 0 -and $stamp -lt [long]::MaxValue) { $stamp }
                }
            }
        }
        $previous = @(Read-Latency | Sort-Object -Unique)
        $last = if ($previous.Count) { $previous[-1] } else { 0L }
        $samples = [Collections.Generic.List[long]]::new()
        $overflow = $false
        Write-Host "Perform '$Scenario' now for $SampleSeconds seconds."
        $timer = [Diagnostics.Stopwatch]::StartNew()
        while ($timer.Elapsed.TotalSeconds -lt $SampleSeconds) {
            Start-Sleep -Milliseconds 350
            $rows = @(Read-Latency | Sort-Object -Unique)
            if ($rows.Count -eq 0) { continue }
            if ($last -gt 0 -and $rows[0] -gt $last) { $overflow = $true }
            foreach ($t in $rows) { if ($t -gt $last) { $samples.Add($t); $last=$t } }
        }
        $r.surface = [ordered]@{ layer=$layer; elapsedSeconds=$timer.Elapsed.TotalSeconds; lostContinuity=$overflow; presentNs=$samples.ToArray() }
    } else { Write-Host 'A unique GPU panel layer was unavailable. Frame timing omitted.' }
}
$name = "cadra-$([datetime]::UtcNow.ToString('yyyyMMdd-HHmmss'))-$([guid]::NewGuid().ToString('N').Substring(0,6))"
$tmp = Join-Path ([IO.Path]::GetTempPath()) "$name.json"
$zip = Join-Path (Get-Location) "$name.zip"
try {
    $r | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 -LiteralPath $tmp
    Compress-Archive -LiteralPath $tmp -DestinationPath $zip
} finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp } }
Write-Host "Review locally before sharing: $zip"
