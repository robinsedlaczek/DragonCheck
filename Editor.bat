@echo off
rem Oeffnet das Projekt im Godot-Editor.
call "%~dp0tools\find-godot.bat" || exit /b 1
start "" "%GODOT%" --path "%~dp0game" --editor
