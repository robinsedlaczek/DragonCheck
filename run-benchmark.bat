@echo off
rem Misst die Bildrate mit Bild. Optional: run-benchmark.bat <Filter> [weitere Optionen]
rem   run-benchmark.bat                  alles, etwa 25 Minuten
rem   run-benchmark.bat pigeons          nur Szenen, deren Kennung "pigeons" enthaelt
rem   run-benchmark.bat "" --bench-quick alles im Kurzlauf, etwa 10 Minuten
call "%~dp0tools\find-godot.bat" || exit /b 1
set "CONSOLE=%GODOT:_win64.exe=_win64_console.exe%"
echo Messlauf fuer die Bildrate.
echo  - Netzteil anschliessen.
echo  - Das Spielfenster im Vordergrund lassen, den Bildschirm nicht sperren.
echo  - Maus und Tastatur waehrend des Laufs nicht benutzen. Esc bricht ab.
echo Die Berichte landen in docs\tests\messungen.
pause
"%CONSOLE%" --path "%~dp0game" --headless --import >nul 2>&1
set "ARG=--bench"
if not "%~1"=="" set "ARG=--bench=%~1"
"%CONSOLE%" --path "%~dp0game" -- %ARG% %2 %3 %4 %5
pause
