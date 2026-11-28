@echo off
rem Sucht die installierte Godot-Engine (winget) und merkt sich den Pfad in GODOT.
set "GODOT="
for %%F in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v*_win64.exe") do set "GODOT=%%~fF"
if not defined GODOT for /f "delims=" %%F in ('where godot 2^>nul') do set "GODOT=%%F"
if not defined GODOT (
  echo Godot wurde nicht gefunden. Bitte installieren: winget install GodotEngine.GodotEngine
  pause
  exit /b 1
)
