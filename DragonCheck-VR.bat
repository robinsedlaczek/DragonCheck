@echo off
rem Startet DragonCheck im VR-Modus (OpenXR, z. B. Meta Quest 3 ueber Link / Air Link).
call "%~dp0tools\find-godot.bat" || exit /b 1
start "" "%GODOT%" --path "%~dp0game" --xr-mode on -- --vr
