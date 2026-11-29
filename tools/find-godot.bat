@echo off
rem Finds the installed Godot engine (winget) and stores its path in GODOT.
set "GODOT="
for %%F in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v*_win64.exe") do set "GODOT=%%~fF"
if not defined GODOT for /f "delims=" %%F in ('where godot 2^>nul') do set "GODOT=%%F"
if not defined GODOT (
  echo Godot was not found. Please install it: winget install GodotEngine.GodotEngine
  pause
  exit /b 1
)
