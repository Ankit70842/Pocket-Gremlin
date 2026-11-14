param(
    [string]$GodotConsole = $env:GODOT_EXE,
    [string]$GodotRuntime,
    [string]$OutputDirectory
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$versionMatch = Select-String -LiteralPath (Join-Path $projectRoot 'project.godot') -Pattern '^config/version="([0-9.]+)"$'
if (-not $versionMatch) { throw 'Missing project version.' }
$version = $versionMatch.Matches[0].Groups[1].Value
if (-not $GodotConsole) { $GodotConsole = Join-Path $projectRoot '.tools/godot/Godot_v4.5.1-stable_win64_console.exe' }
if (-not $GodotRuntime) { $GodotRuntime = Join-Path $projectRoot '.tools/godot/Godot_v4.5.1-stable_win64.exe' }
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $projectRoot "build/PocketGremlin-$version" }
foreach ($executable in @($GodotConsole, $GodotRuntime)) {
    if (-not (Test-Path -LiteralPath $executable)) { throw "Missing Godot executable: $executable" }
}
New-Item -ItemType Directory -Force $OutputDirectory | Out-Null
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path
$oldAppData = $env:APPDATA
$oldLocalAppData = $env:LOCALAPPDATA
function Invoke-CheckedGodot([string[]]$Arguments) {
    $ErrorActionPreference = 'Continue'
    $output = & $GodotConsole @Arguments 2>&1
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $output | ForEach-Object { Write-Host $_ }
    $bad = $output | Where-Object { "$_" -match 'SCRIPT ERROR:|Parse Error:|ERROR:' -and "$_" -notmatch 'Failed to read the root certificate store' }
    if ($code -ne 0 -or $bad) { throw 'Godot package build or smoke check failed.' }
}
try {
    $env:APPDATA = Join-Path $projectRoot '.tools/package-profile'
    $env:LOCALAPPDATA = Join-Path $projectRoot '.tools/package-local'
    New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    # A unique intermediate avoids replacing a pack that a running process holds open.
    $pack = Join-Path $projectRoot ".tools/package-$([Guid]::NewGuid().ToString('N')).pck"
    Invoke-CheckedGodot @('--headless', '--path', $projectRoot, '--export-pack', 'Windows Desktop', $pack)
    if ((Get-Item -LiteralPath $pack).Length -lt 1024) { throw 'Exported resource pack is unexpectedly small.' }
    Invoke-CheckedGodot @('--headless', '--path', $OutputDirectory, '--main-pack', $pack, '--quit-after', '5')
    Copy-Item -LiteralPath $pack -Destination (Join-Path $OutputDirectory 'PocketGremlin.pck') -Force
    Copy-Item -LiteralPath $GodotRuntime -Destination (Join-Path $OutputDirectory 'Godot.exe') -Force
    foreach ($notice in @('GODOT-LICENSE.txt', 'GODOT-COPYRIGHT.txt')) {
        Copy-Item -LiteralPath (Join-Path $projectRoot "third_party/$notice") -Destination (Join-Path $OutputDirectory $notice) -Force
    }
    $launcher = @'
@echo off
setlocal
cd /d "%~dp0"
start "Pocket Gremlin" "%~dp0Godot.exe" --main-pack "%~dp0PocketGremlin.pck"
'@
    Set-Content -LiteralPath (Join-Path $OutputDirectory 'Start Pocket Gremlin.cmd') -Value $launcher -Encoding Ascii
    $instructions = @'
POCKET GREMLIN

Double-click Start Pocket Gremlin.cmd. Keep all these files together.
No Godot installation, account or internet connection is needed.

Click the creature to pet it. Drag it to move the window.
Use To desktop for your roaming roommate. Right-click or Open room returns.
Care: choose food and Feed, choose a toy and Play, pick an unlocked outfit.
Tap the ball to bat it, move the feather, or tap the cardboard box.
Nap/Wake controls sleep. Normal interaction earns experience and accessories.
Focus: custom 1-180 minute focus and 1-60 minute breaks; pause, reset or stop.
Sessions and focused time are tracked locally. Breaks start only when requested.
Settings: sound (muted initially), volume, speed, scale, animation, wandering,
contextual antics, click-through, on-top, backdrop and opt-in Windows startup.
Scroll the Settings tab to see every option. Reset requires confirmation and
keeps an archive of your previous save.
To tray minimizes the app; its tray menu restores, pauses or quits it. The taskbar
entry remains as a fallback because Godot cannot hide its main window.
Use Quit to save and close. Launch only one copy at a time.

Progress saves every 30 seconds and on Quit in:
%APPDATA%/Godot/app_userdata/Pocket Gremlin/companion.json
A .bak file preserves the previous valid save. A resumed focus session is paused.
The companion does not lose needs while the app is closed.
Existing v0.1.0 saves migrate automatically; original outfits and progress remain.

This local bundle uses the official Godot 4.5.1 editor binary as its runtime,
which makes it larger than an export-template release. Godot license and third-
party notices are included. A license for the original project is not yet selected.
No analytics, microphone access, accounts, background service or AI API calls.
'@
    Set-Content -LiteralPath (Join-Path $OutputDirectory 'READ ME.txt') -Value $instructions -Encoding Ascii
    $zip = "$OutputDirectory.zip"
    Compress-Archive -LiteralPath $OutputDirectory -DestinationPath $zip -Force
    Write-Host "Portable bundle: $OutputDirectory"
    Write-Host "ZIP: $zip"
} finally {
    $env:APPDATA = $oldAppData
    $env:LOCALAPPDATA = $oldLocalAppData
}
