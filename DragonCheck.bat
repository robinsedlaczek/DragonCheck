@echo off
rem Starts DragonCheck in fullscreen.
call "%~dp0tools\find-godot.bat" || exit /b 1
start "" "%GODOT%" --path "%~dp0game" --fullscreen %*
