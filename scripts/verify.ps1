param([string]$GodotExe = $env:GODOT_EXE, [switch]$Capture)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not $GodotExe) {
    $GodotExe = Join-Path $projectRoot '.tools/godot/Godot_v4.5.1-stable_win64_console.exe'
}
if (-not (Test-Path -LiteralPath $GodotExe)) { throw 'Set GODOT_EXE or pass -GodotExe with a Godot 4.5+ console executable.' }
# Keep verification saves and engine settings separate from the real companion.
$oldAppData = $env:APPDATA
$oldLocalAppData = $env:LOCALAPPDATA
try {
    $env:APPDATA = Join-Path $projectRoot '.tools/test-profile'
    $env:LOCALAPPDATA = Join-Path $projectRoot '.tools/test-local'
    New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    $steps = @(
        @('--headless', '--path', $projectRoot, '--editor', '--import'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_state.gd'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_save.gd'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_upgrade.gd'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_evolution.gd'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_motion_game.gd'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_behavior.gd'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_visual.gd'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_desktop.gd'),
        @('--headless', '--path', $projectRoot, '--script', 'tests/test_app.gd')
    )
    if ($Capture) {
        $steps += ,@('--path', $projectRoot, '--script', 'tests/test_app.gd', '--', '--capture')
        $steps += ,@('--path', $projectRoot, '--script', 'tests/test_visual.gd', '--', '--capture')
    }
    foreach ($arguments in $steps) {
        # Windows PowerShell wraps native stderr as ErrorRecord objects. Collect
        # them for explicit checking instead of stopping before we read exit status.
        $ErrorActionPreference = 'Continue'
        $output = & $GodotExe @arguments 2>&1
        $exitCode = $LASTEXITCODE
        $ErrorActionPreference = 'Stop'
        $output | ForEach-Object { Write-Host $_ }
        # Godot can return zero for a script parse error. Inspect diagnostics too.
        $badLines = $output | Where-Object { "$_" -match 'SCRIPT ERROR:|Parse Error:|FAIL:|ERROR:' -and "$_" -notmatch 'Failed to read the root certificate store' }
        if ($exitCode -ne 0 -or $badLines) { throw "Godot verification failed: $($arguments -join ' ')" }
    }
    Write-Host 'All verification steps passed.'
} finally {
    $env:APPDATA = $oldAppData
    $env:LOCALAPPDATA = $oldLocalAppData
}
