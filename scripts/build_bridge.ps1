param([string]$Compiler = 'C:/msys64/ucrt64/bin/gcc.exe')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath $Compiler)) { throw 'Pass -Compiler with a MinGW-w64 gcc executable.' }
$output = Join-Path $projectRoot 'native/bin'
New-Item -ItemType Directory -Force $output | Out-Null
& $Compiler -O2 -Wall -Wextra -Werror -static -s -municode (Join-Path $projectRoot 'native/bridge.c') -o (Join-Path $output 'pocket-gremlin-bridge.exe') -luser32
if ($LASTEXITCODE -ne 0) { throw 'Native bridge compilation failed.' }
Write-Host 'Built parent-restricted Windows bridge.'
