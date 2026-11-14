param([string]$GodotRuntime)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not $GodotRuntime) { $GodotRuntime = Join-Path $projectRoot '.tools/godot/Godot_v4.5.1-stable_win64.exe' }
if (-not (Test-Path -LiteralPath $GodotRuntime)) { throw 'Pass -GodotRuntime with the Windows Godot executable.' }
$oldAppData = $env:APPDATA
$oldLocalAppData = $env:LOCALAPPDATA
try {
    $env:APPDATA = Join-Path $projectRoot '.tools/benchmark-profile'
    $env:LOCALAPPDATA = Join-Path $projectRoot '.tools/benchmark-local'
    New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    $log = Join-Path $projectRoot '.tools/benchmark.log'
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $arguments = @('--path', ('"{0}"' -f $projectRoot), '--script', 'tests/benchmark.gd', '--log-file', ('"{0}"' -f $log))
    $benchmarkProcess = Start-Process -FilePath $GodotRuntime -ArgumentList $arguments -WindowStyle Hidden -PassThru
    $peakMemory = 0L
    $cpuSeconds = 0.0
    while (-not $benchmarkProcess.HasExited -and $watch.Elapsed.TotalSeconds -lt 45) {
        try {
            $benchmarkProcess.Refresh()
            $peakMemory = [Math]::Max($peakMemory, $benchmarkProcess.WorkingSet64)
            $cpuSeconds = $benchmarkProcess.TotalProcessorTime.TotalSeconds
        } catch {
            if (-not $benchmarkProcess.HasExited) { throw }
        }
        Start-Sleep -Milliseconds 500
    }
    if (-not $benchmarkProcess.HasExited) {
        Stop-Process -Id $benchmarkProcess.Id -Force
        throw 'Benchmark timed out after 45 seconds.'
    }
    $watch.Stop()
    Get-Content -LiteralPath $log
    if (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|FAIL:|ERROR:' -Quiet) { throw 'Benchmark emitted an error; inspect its log.' }
    $metrics = [ordered]@{
        elapsed_seconds = $watch.Elapsed.TotalSeconds
        cpu_seconds = $cpuSeconds
        logical_processors = [Environment]::ProcessorCount
        average_cpu_percent_all_cores = 100 * $cpuSeconds / $watch.Elapsed.TotalSeconds / [Environment]::ProcessorCount
        peak_working_set_mb = $peakMemory / 1MB
    }
    $metrics | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $projectRoot '.tools/process-metrics.json')
    $metrics | ConvertTo-Json
} finally {
    $env:APPDATA = $oldAppData
    $env:LOCALAPPDATA = $oldLocalAppData
}
