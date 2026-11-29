@echo off
rem Opens the project in the Godot editor.
call "%~dp0tools\find-godot.bat" || exit /b 1
start "" "%GODOT%" --path "%~dp0game" --editor
