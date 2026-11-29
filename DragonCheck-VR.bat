@echo off
rem Starts DragonCheck in VR mode (OpenXR, e.g. Meta Quest 3 via Link / Air Link).
call "%~dp0tools\find-godot.bat" || exit /b 1
start "" "%GODOT%" --path "%~dp0game" --xr-mode on -- --vr
