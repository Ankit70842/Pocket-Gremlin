@echo off
setlocal
cd /d "%~dp0"
set "GREMLIN_GODOT=%~dp0.tools\godot\Godot_v4.5.1-stable_win64.exe"
if exist "%GREMLIN_GODOT%" goto launch
if defined GODOT_EXE set "GREMLIN_GODOT=%GODOT_EXE%"
if exist "%GREMLIN_GODOT%" goto launch
echo Godot could not be found.
echo Open project.godot in Godot 4.5 or newer and press F6, or set GODOT_EXE.
echo See README.md for setup instructions.
pause
exit /b 1
:launch
start "Pocket Gremlin" "%GREMLIN_GODOT%" --path "%~dp0."
