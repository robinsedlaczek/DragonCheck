@echo off
rem Runs the automated tests. Optional: run-tests.bat <filter>
call "%~dp0tools\find-godot.bat" || exit /b 1
set "CONSOLE=%GODOT:_win64.exe=_win64_console.exe%"
"%CONSOLE%" --path "%~dp0game" --headless --import >nul 2>&1
if "%~1"=="" (
  "%CONSOLE%" --path "%~dp0game" --headless -- --test
) else (
  "%CONSOLE%" --path "%~dp0game" --headless -- --test=%~1
)
if errorlevel 1 (echo TESTS FAILED) else (echo ALL TESTS PASSED)
pause
