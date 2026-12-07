@echo off
setlocal
rem ASHROOT: what the game asks of this PC's graphics card.
rem Double-click this file, or drag a Godot 4.7.2 .exe onto it.
rem The game walks through the town and the six floors by itself in a window. Leave it alone until it closes
rem (a few minutes). The result is then in perf_report.txt in this folder: one line a place, with the frames a
rem second this PC reached, and "PERF TEST all", the game's own verdict. Below them come this file's own lines,
rem which begin with "perf_test.bat:". The last one says ok or FAILED for the whole run.
rem It has never run on Windows. tools\ci\bat_test.bat tests it there; tools/ci/bat_check.py checks its line ends.

rem A variable named ERRORLEVEL would hide Godot's exit code below (Microsoft's page on "if").
set "ERRORLEVEL="
set "HERE=%~dp0"
set "EXE=Godot_v4.7.2-stable_win64.exe"
set "FULL=%HERE%perf_report_full.txt"
set "REPORT=%HERE%perf_report.txt"
set "ERRLIST=%TEMP%\ashroot_perf_errors.txt"
set "GATE=%TEMP%\ashroot_perf_gate.txt"
rem Windows' own find, by its full name: another program called find can come first on the PATH.
set "FIND=%SystemRoot%\System32\find.exe"
rem what this file ends with: 0 only when everything went right
set "RESULT=1"

rem The reports of an earlier run go first, so that neither can be read as this run's. del does not say when
rem it fails (finding 7.3): a report still there afterwards stops this file before anything runs.
if exist "%FULL%" del "%FULL%"
if exist "%FULL%" goto :old_report
if exist "%REPORT%" del "%REPORT%"
if exist "%REPORT%" goto :old_report

rem Godot, in this order: an .exe dragged onto this file, the .exe in this folder, the .exe beside this folder,
rem godot on the PATH. :try (at the end) looks into a folder named like the .exe instead of starting it.
set "GODOT="
call :try "%~1"
call :try "%HERE%%EXE%"
call :try "%HERE%..\%EXE%"
if not defined GODOT for /f "delims=" %%G in ('where godot 2^>nul') do call :try "%%G"
if not defined GODOT goto :no_godot
echo Godot: "%GODOT%"

rem A copy that was never imported has no .godot folder: the game would not find its own scripts.
if not exist "%HERE%.godot\global_script_class_cache.cfg" goto :not_imported

echo Measuring. The game window opens now. Leave it alone until it closes.
start "" /wait "%GODOT%" --path "%HERE%." --disable-vsync --log-file "%FULL%" -- --autotest --at-scene=perf --at-speed=1 --at-seed=11 --at-quality=2
rem Godot's exit code, read on the very next line: start /wait passes it on.
set "CODE=%errorlevel%"

rem No log at all: Godot did not run the game, or could not write the log.
if not exist "%FULL%" goto :no_report
rem The report keeps the game's PERF lines. This file's own lines are added below them by :note.
findstr /c:"PERF " "%FULL%" > "%REPORT%"
rem BAD becomes 1 when anything went wrong.
set "BAD=0"

rem Script errors. The report keeps only PERF lines, so they are counted here: each is one line of the log.
findstr /c:"SCRIPT ERROR" "%FULL%" > "%ERRLIST%"
set "ERRORS=0"
for /f "usebackq delims=" %%L in ("%ERRLIST%") do set /a ERRORS+=1
del "%ERRLIST%"
if not "%ERRORS%"=="0" set "BAD=1"
if not "%ERRORS%"=="0" call :note "perf_test.bat: script errors in this run: %ERRORS%. The readings cannot be trusted."
if not "%ERRORS%"=="0" call :note "perf_test.bat: the errors are in perf_report_full.txt beside this file."

rem The game's verdict is the line PERF TEST all, its last. It ends in ok or in FAILED.
findstr /c:"PERF TEST all" "%FULL%" > "%GATE%"
rem The line is missing: the run did not finish (the window was closed, or the game stopped).
"%FIND%" "PERF TEST all" "%GATE%" > nul
if errorlevel 1 goto :gate_missing
rem find ends with 0 when it found the text, 1 when not: each answer is read on the line after it.
"%FIND%" "-> ok" "%GATE%" > nul
if not errorlevel 1 goto :gate_ok
"%FIND%" "-> FAILED" "%GATE%" > nul
if not errorlevel 1 goto :gate_failed
goto :gate_torn

:gate_ok
call :note "perf_test.bat: the game's verdict is ok: all seven places are within their budget on this PC."
goto :gate_done

:gate_failed
set "BAD=1"
call :note "perf_test.bat: the game's verdict is FAILED: a place is over its budget or did not arrive,"
call :note "perf_test.bat: or models are missing. The PERF TEST lines above say which."
goto :gate_done

:gate_torn
set "BAD=1"
call :note "perf_test.bat: the game's verdict line ends in neither ok nor FAILED, so there is no verdict."
goto :gate_done

:gate_missing
set "BAD=1"
call :note "perf_test.bat: the run did not finish, so there is no verdict: the game's last line is missing."
call :note "perf_test.bat: was the game window closed before the game closed it? If the game had stopped"
call :note "perf_test.bat: moving, an error may have stopped it: see perf_report_full.txt beside this file."
goto :gate_done

:gate_done
del "%GATE%"
rem Godot ended with an error code.
if not "%CODE%"=="0" set "BAD=1"
if not "%CODE%"=="0" call :note "perf_test.bat: Godot ended with code %CODE%, not 0."

rem The last line: the success text only when nothing above went wrong.
if "%BAD%"=="0" call :note "perf_test.bat: ok. The run finished, its verdict is ok, and no script error."
if "%BAD%"=="0" set "RESULT=0"
if "%BAD%"=="1" call :note "perf_test.bat: FAILED. The lines above say why. The whole log is perf_report_full.txt."
echo.
type "%REPORT%"
echo.
echo This is saved as "%HERE%perf_report.txt". The whole log is perf_report_full.txt beside it.
goto :end

:no_godot
call :note "perf_test.bat: Godot 4.7.2 was not found, so nothing was measured. FAILED"
echo Godot 4.7.2 was not found.
echo Drag Godot_v4.7.2-stable_win64.exe onto this file, or put it beside the ASHROOT folder.
goto :end

:not_imported
call :note "perf_test.bat: this copy of ASHROOT was never imported, so nothing was measured. FAILED"
type "%REPORT%"
echo The game would not find its own scripts: "%HERE%.godot\global_script_class_cache.cfg" is missing.
echo Import it once, as the section "Run it" of README.md says: if this folder is a git clone, first run
echo tools\get_models.bat to get the 3D models. Then open the project once in the Godot editor, wait until it
echo has finished importing, and close it. Then start this file again.
goto :end

:no_report
call :note "perf_test.bat: the game wrote no log, so there is no report. FAILED"
echo.
type "%REPORT%"
echo Godot ended with code %CODE%. If no game window opened, check that "%GODOT%" is Godot 4.7.2.
goto :end

:old_report
rem Nothing is added to the old report and it is not shown: its lines, an old "ok" among them, are not this run's.
echo An earlier run's report could not be deleted, so it could be taken for this run's. Nothing was measured.
if exist "%FULL%" echo It is still there: "%FULL%".
if exist "%REPORT%" echo It is still there: "%REPORT%".
echo If it is open in another program, close it there; if it is read-only, delete it by hand. FAILED
goto :end

:end
rem tools\ci\bat_test.bat sets ASHROOT_NO_PAUSE, so that there this file does not wait for a key.
if not defined ASHROOT_NO_PAUSE pause
exit /b %RESULT%

:note
rem Adds one line to perf_report.txt: the first argument, without its quotes.
rem The texts given to it hold no character that cmd.exe treats as special: no angle bracket, ampersand,
rem bar, caret or percent sign once expanded.
echo %~1 >> "%REPORT%"
exit /b 0

:try
rem One place where Godot may be, the first argument: sets GODOT when Godot is there.
rem Nothing to do once GODOT is set, or for an empty argument.
if defined GODOT exit /b 0
if "%~1"=="" exit /b 0
rem A folder that holds the .exe, as Windows' "Extract All" makes of the Godot zip (finding I5): the .exe inside.
if exist "%~f1\%EXE%" set "GODOT=%~f1\%EXE%"
rem ... unless that too is a folder: a name with "\" at its end exists only when it is a folder.
if defined GODOT if exist "%GODOT%\" set "GODOT="
if defined GODOT exit /b 0
rem Any other folder is not Godot, even one named like the .exe.
if exist "%~f1\" exit /b 0
if exist "%~f1" set "GODOT=%~f1"
exit /b 0
