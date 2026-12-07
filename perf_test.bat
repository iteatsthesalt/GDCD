@echo off
setlocal
rem ASHROOT: what the game asks of this PC's graphics card.
rem Double-click this file, or drag a Godot 4.7.2 .exe onto it.
rem The game walks through the town and the six floors by itself in a window. Leave it alone until it closes
rem (a few minutes). The result is then in perf_report.txt in this folder: one line a place, with the frames a
rem second this PC reached, and "PERF TEST all" at the end.

set "HERE=%~dp0"
set "GODOT="
if not "%~1"=="" if exist "%~1" set "GODOT=%~1"
if not defined GODOT if exist "%HERE%Godot_v4.7.2-stable_win64.exe" set "GODOT=%HERE%Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "%HERE%..\Godot_v4.7.2-stable_win64.exe" set "GODOT=%HERE%..\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT for /f "delims=" %%G in ('where godot 2^>nul') do if not defined GODOT set "GODOT=%%G"
if not defined GODOT (
  echo Godot 4.7.2 was not found.
  echo Drag Godot_v4.7.2-stable_win64.exe onto this file, or put it beside the ASHROOT folder.
  pause
  exit /b 1
)

echo Measuring with "%GODOT%"
echo The game window opens now. Leave it alone until it closes.
if exist "%HERE%perf_report_full.txt" del "%HERE%perf_report_full.txt"
start "" /wait "%GODOT%" --path "%HERE%." --disable-vsync --log-file "%HERE%perf_report_full.txt" -- --autotest --at-scene=perf --at-speed=1 --at-seed=11 --at-quality=2

if not exist "%HERE%perf_report_full.txt" (
  echo The game wrote no report. Was the first import finished? Open the project in Godot once, then try again.
  pause
  exit /b 1
)
findstr /c:"PERF " "%HERE%perf_report_full.txt" > "%HERE%perf_report.txt"
echo.
type "%HERE%perf_report.txt"
echo.
echo This is saved as "%HERE%perf_report.txt". The whole log is perf_report_full.txt beside it.
pause
