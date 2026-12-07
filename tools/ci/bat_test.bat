@echo off
setlocal
rem ASHROOT: tests for play.bat and perf_test.bat, for whoever has Windows. It has never run yet.
rem   tools\ci\bat_test.bat
rem It starts no game. In a scratch folder under TEMP it makes a stand-in project folder per case, with copies
rem of the two files, and runs them there. Where a case needs Godot to run, a stand-in for Godot is dragged
rem onto them: fake_godot.cmd, made per case. It copies itself to godot_ran.txt, to show it was started,
rem copies the case's log.txt (if there is one) to where perf_test.bat reads the game's log, and ends with
rem code 0. The two files start it as they start Godot, with start /wait: start runs a batch file in a new
rem window, which the stand-in closes with exit 0.
rem Prints one line a case, BAT TEST name: what was checked, ending in ok or FAILED; then BAT TEST all.
rem Ends with 0 when every case is ok.
rem The cases are those of docs/reviews_2026-12-06/phase2.md, findings I5 and I6: godot_folder, not_imported,
rem no_log, perf_cut. The fifth, script_error, is from the plan's ruling: a script error is never a success.

set "ROOT=%~dp0..\..\"
set "EXE=Godot_v4.7.2-stable_win64.exe"
rem Windows' own find, by its full name: another program called find can come first on the PATH.
set "FIND=%SystemRoot%\System32\find.exe"
rem The two files' success texts. No case may print them.
set "PLAY_OK=The play log and the flagged pictures are in"
set "PERF_OK=perf_test.bat: ok."
rem play.bat and perf_test.bat do not wait for a key when this is set.
set "ASHROOT_NO_PAUSE=1"
set "FAILS=0"
if not defined TEMP goto :no_temp
set "W=%TEMP%\ashroot_bat_test"
if exist "%W%" rd /s /q "%W%"
mkdir "%W%"
echo The scratch folder is "%W%". It is left there to be looked at.

call :godot_folder
call :not_imported
call :no_log
call :perf_cut
call :script_error

if "%FAILS%"=="0" echo BAT TEST all: 5 cases, 0 failed -^> ok
if not "%FAILS%"=="0" echo BAT TEST all: 5 cases, %FAILS% failed -^> FAILED
if "%FAILS%"=="0" exit /b 0
exit /b 1

:no_temp
echo BAT TEST all: TEMP is not set, so there is no scratch folder and nothing was tested -^> FAILED
exit /b 1

:godot_folder
rem I5: Windows' "Extract All" on the Godot zip makes a folder named like the .exe, with the .exe inside.
rem Put beside the project folder, the folder must not be taken for Godot: the .exe inside it must be.
rem The copy is not imported, so neither file starts what it found. The .exe here is an empty file.
call :project godot_folder
mkdir "%C%\%EXE%"
type nul > "%C%\%EXE%\%EXE%"
call "%P%\play.bat" < nul > "%C%\out_play.txt" 2>&1
call "%P%\perf_test.bat" < nul > "%C%\out_perf.txt" 2>&1
set "BAD="
call :has "%C%\out_play.txt" "%EXE%\%EXE%" "play.bat did not take the .exe inside the folder"
call :lacks "%C%\out_play.txt" "%PLAY_OK%" "play.bat printed its success text"
call :has "%C%\out_perf.txt" "%EXE%\%EXE%" "perf_test.bat did not take the .exe inside the folder"
call :lacks "%C%\out_perf.txt" "%PERF_OK%" "perf_test.bat printed its success text"
call :verdict godot_folder "both files took the .exe inside the folder named like it"
exit /b 0

:not_imported
rem I6: a copy without .godot\global_script_class_cache.cfg was never imported. Both files must say so and
rem start nothing.
call :project not_imported
call "%P%\play.bat" "%FAKE%" < nul > "%C%\out_play.txt" 2>&1
call "%P%\perf_test.bat" "%FAKE%" < nul > "%C%\out_perf.txt" 2>&1
set "BAD="
call :has "%C%\out_play.txt" "was never imported" "play.bat did not say the copy was never imported"
call :lacks "%C%\out_play.txt" "%PLAY_OK%" "play.bat printed its success text"
call :has "%C%\out_perf.txt" "was never imported" "perf_test.bat did not say the copy was never imported"
call :lacks "%C%\out_perf.txt" "%PERF_OK%" "perf_test.bat printed its success text"
if exist "%C%\godot_ran.txt" set "BAD=Godot was started all the same"
call :verdict not_imported "both files said the copy was never imported, and started nothing"
exit /b 0

:no_log
rem I6: Godot ran and wrote no log. play.bat must say there is no play log, perf_test.bat that there is no
rem report. An empty folder stands in for APPDATA, so that the owner's own play log is not found.
call :project no_log imported
set "APPDATA_KEPT=%APPDATA%"
set "APPDATA=%C%\appdata"
mkdir "%C%\appdata"
call "%P%\play.bat" "%FAKE%" < nul > "%C%\out_play.txt" 2>&1
set "APPDATA=%APPDATA_KEPT%"
call "%P%\perf_test.bat" "%FAKE%" < nul > "%C%\out_perf.txt" 2>&1
set "BAD="
call :has "%C%\out_play.txt" "The game wrote no play log" "play.bat did not say there is no play log"
call :lacks "%C%\out_play.txt" "%PLAY_OK%" "play.bat printed its success text"
call :has "%C%\out_perf.txt" "the game wrote no log" "perf_test.bat did not say there is no log"
call :lacks "%C%\out_perf.txt" "%PERF_OK%" "perf_test.bat printed its success text"
if not exist "%C%\godot_ran.txt" set "BAD=the stand-in for Godot was never started"
call :verdict no_log "Godot ran and wrote nothing, and both files said so"
exit /b 0

:perf_cut
rem I6: the log of a run that was cut short, as when the game window is closed by hand: the setup line and
rem one place, and no PERF TEST all. perf_test.bat must say the run did not finish, in the window and in
rem perf_report.txt.
call :project perf_cut imported
echo [AT]    1.0 PERF setup: test card, 1920x1080, quality 2, made by bat_test > "%C%\log.txt"
echo [AT]    9.0 PERF TEST town: 1 triangles (cap 19000000), 1 MB (cap 2048), 60 fps (floor 50) -^> ok >> "%C%\log.txt"
call "%P%\perf_test.bat" "%FAKE%" < nul > "%C%\out_perf.txt" 2>&1
set "BAD="
call :has "%C%\out_perf.txt" "the run did not finish" "perf_test.bat did not say the run did not finish"
call :has "%P%\perf_report.txt" "the run did not finish" "perf_report.txt does not say the run did not finish"
call :lacks "%C%\out_perf.txt" "%PERF_OK%" "perf_test.bat printed its success text"
call :verdict perf_cut "perf_test.bat said the run did not finish, in the window and in perf_report.txt"
exit /b 0

:script_error
rem The log of a finished run whose verdict is ok, with one script error in it. perf_test.bat must count it,
rem in the window and in perf_report.txt, tell the game's verdict, and not print its success text.
call :project script_error imported
echo [AT]    1.0 PERF setup: test card, 1920x1080, quality 2, made by bat_test > "%C%\log.txt"
echo SCRIPT ERROR: made by bat_test >> "%C%\log.txt"
echo [AT]   15.1 PERF TEST all: 7 places, 0 over budget -^> ok >> "%C%\log.txt"
call "%P%\perf_test.bat" "%FAKE%" < nul > "%C%\out_perf.txt" 2>&1
set "BAD="
call :has "%C%\out_perf.txt" "script errors in this run: 1." "perf_test.bat did not count the script error"
call :has "%P%\perf_report.txt" "script errors in this run: 1." "perf_report.txt does not count the script error"
call :has "%C%\out_perf.txt" "the game's verdict is ok" "perf_test.bat did not tell the game's verdict"
call :lacks "%C%\out_perf.txt" "%PERF_OK%" "perf_test.bat printed its success text"
call :verdict script_error "perf_test.bat counted the script error, told the verdict, and did not say ok"
exit /b 0

:project
rem Makes the stand-in project folder for one case: C is the case's folder, P the project folder in it, FAKE
rem the stand-in for Godot. The first argument is the case's name. With a second argument, imported, the
rem project also gets .godot\global_script_class_cache.cfg, as an imported copy has.
set "C=%W%\%~1"
set "P=%C%\ASHROOT"
set "FAKE=%C%\fake_godot.cmd"
mkdir "%P%"
copy /y "%ROOT%play.bat" "%P%\" > nul
copy /y "%ROOT%perf_test.bat" "%P%\" > nul
if "%~2"=="imported" mkdir "%P%\.godot"
if "%~2"=="imported" type nul > "%P%\.godot\global_script_class_cache.cfg"
rem Each line below ends in a space before the redirection, so that no digit is taken for a handle.
echo @echo off > "%FAKE%"
echo copy /y "%FAKE%" "%C%\godot_ran.txt" >> "%FAKE%"
echo if exist "%C%\log.txt" copy /y "%C%\log.txt" "%P%\perf_report_full.txt" >> "%FAKE%"
echo exit 0 >> "%FAKE%"
exit /b 0

:has
rem Sets BAD to the third argument when the file named first does not hold the text given second.
rem find ends with 0 when it found the text, 1 when not, 2 when the file is missing.
"%FIND%" "%~2" "%~1" > nul
if errorlevel 1 set "BAD=%~3"
exit /b 0

:lacks
rem Sets BAD to the third argument when the file named first holds the text given second.
"%FIND%" "%~2" "%~1" > nul
if not errorlevel 1 set "BAD=%~3"
exit /b 0

:verdict
rem Prints the case's line: its name is the first argument, what it checked the second.
if defined BAD set /a FAILS+=1
if defined BAD echo BAT TEST %~1: %BAD% -^> FAILED
if not defined BAD echo BAT TEST %~1: %~2 -^> ok
exit /b 0
