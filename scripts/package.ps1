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
if (-not $GodotRuntime) {
    $release = Join-Path $projectRoot '.tools/godot-release/windows_release_x86_64.exe'
    $GodotRuntime = if (Test-Path -LiteralPath $release) { $release } else { Join-Path $projectRoot '.tools/godot/Godot_v4.5.1-stable_win64.exe' }
}
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $projectRoot "build/PocketGremlin-$version" }
foreach ($executable in @($GodotConsole, $GodotRuntime)) {
    if (-not (Test-Path -LiteralPath $executable)) { throw "Missing Godot executable: $executable" }
}
$bridge = Join-Path $projectRoot 'native/bin/pocket-gremlin-bridge.exe'
if (-not (Test-Path -LiteralPath $bridge)) { throw 'Build the native bridge first: scripts/build_bridge.ps1' }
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
    Copy-Item -LiteralPath $GodotRuntime -Destination (Join-Path $OutputDirectory 'PocketGremlin.exe') -Force
    $provenance = Join-Path $projectRoot '.tools/godot-release/source.json'
    if ((Split-Path -Leaf $GodotRuntime) -eq 'windows_release_x86_64.exe' -and (Test-Path -LiteralPath $provenance)) {
        Copy-Item -LiteralPath $provenance -Destination (Join-Path $OutputDirectory 'RUNTIME-SOURCE.json') -Force
    }
    New-Item -ItemType Directory -Force (Join-Path $OutputDirectory 'native/bin') | Out-Null
    Copy-Item -LiteralPath $bridge -Destination (Join-Path $OutputDirectory 'native/bin/pocket-gremlin-bridge.exe') -Force
    foreach ($notice in @('GODOT-LICENSE.txt', 'GODOT-COPYRIGHT.txt')) {
        Copy-Item -LiteralPath (Join-Path $projectRoot "third_party/$notice") -Destination (Join-Path $OutputDirectory $notice) -Force
    }
    $launcher = @'
@echo off
setlocal
cd /d "%~dp0"
start "Pocket Gremlin" "%~dp0PocketGremlin.exe" --main-pack "%~dp0PocketGremlin.pck"
'@
    Set-Content -LiteralPath (Join-Path $OutputDirectory 'Start Pocket Gremlin.cmd') -Value $launcher -Encoding Ascii
    $instructions = @'
POCKET GREMLIN

Double-click Start Pocket Gremlin.cmd. Keep all these files together.
No Godot installation, account or internet connection is needed.

Meet Dewkin, your original cloud-forest companion. Only the creature appears.
Click it for Feed, Pet, Play, Dress up, Focus and More. Drag it gently to move.
Right-click opens preferences. Menus close when dismissed; no permanent toolbar.
Pet enables a short gentle mouse-stroking mode. Cookies are its favorite food;
the cardboard box is its favorite toy. Tap the ball or box, or tease with a feather.
Star catch is an optional 20-second mini-game with a saved local high score.
Dress up includes color tints and a visual evolution preview. New forms need
eligibility and confirmation; you can always return to any earned form.
Focus opens a dismissible timer with custom focus/break durations and statistics.
More contains status, nap, sound/mute, motion, scale, speed, click-through,
always-on-top, tray, opt-in Windows startup and a confirmed backed-up reset.
Enable Chill mode in More to preserve hunger/joy and silence chatter while
keeping sleep, wandering, care actions and progression available.
The native bridge hides the creature to the tray without a taskbar button.
Use the tray menu to show it, open preferences, pause or save and quit.
Keep all files together, including native/bin. Launch only one copy at a time.

Progress saves every 30 seconds and on Quit in:
%APPDATA%/Godot/app_userdata/Pocket Gremlin/companion.json
A .bak file preserves the previous valid save. A resumed focus session is paused.
The companion does not lose needs while the app is closed.
Existing v0.1/v0.2 saves migrate automatically; old progress and outfits remain.
Original saves are kept as .v1-backup/.v2-backup before migration.

This local bundle uses official Godot 4.5.1 with original generated creature art,
SVG icons and synthesized sound. Engine/dependency license notices are included.
A license for the original project has not yet been selected.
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
