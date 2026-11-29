@echo off
rem Measures the frame rate with rendering. Optional: run-benchmark.bat <filter> [more options]
rem   run-benchmark.bat                  everything, about 25 minutes
rem   run-benchmark.bat pigeons          only scenes whose id contains "pigeons"
rem   run-benchmark.bat "" --bench-quick everything as a short run, about 10 minutes
call "%~dp0tools\find-godot.bat" || exit /b 1
set "CONSOLE=%GODOT:_win64.exe=_win64_console.exe%"
echo Frame-rate benchmark.
echo  - Plug in the power supply.
echo  - Keep the game window in the foreground, do not lock the screen.
echo  - Do not use mouse or keyboard during the run. Esc aborts.
echo The reports land in docs\tests\benchmarks.
pause
"%CONSOLE%" --path "%~dp0game" --headless --import >nul 2>&1
set "ARG=--bench"
if not "%~1"=="" set "ARG=--bench=%~1"
"%CONSOLE%" --path "%~dp0game" -- %ARG% %2 %3 %4 %5
pause
