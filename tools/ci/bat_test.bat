@echo off
rem Delayed expansion off, whatever this PC's default (finding 7.6): the C# source below holds "!=".
setlocal DisableDelayedExpansion
rem ASHROOT: tests for play.bat and perf_test.bat, for whoever has Windows. It has never run yet.
rem Best run from a Command Prompt, so that its lines stay on screen:
rem   tools\ci\bat_test.bat
rem Double-clicked, it waits for a key at the end before its window closes.
rem
rem It starts no game. In a scratch folder under TEMP it makes, per case, a stand-in project folder named
rem "ASHROOT (a b)", a name with a space and brackets, with copies of the two files, and runs them there.
rem Where a case needs Godot to run, a stand-in for Godot takes its place: fake_godot.exe, a program of a few
rem lines of C# that this file writes and compiles once with the C# compiler that Windows carries (.NET
rem Framework 4, CSC below). The stand-in writes godot_ran.txt into the case's folder (the variable FAKE_CASE)
rem to show it was started, copies the case's log.txt, if there is one, to the file named after --log-file,
rem adds a line to the file the variable FAKE_PLAYLOG names, when it is set, as the game adds to its play log,
rem and ends with code 0. It must be a program: the two files start Godot with start /wait and a quoted
rem argument after it, which cannot start a batch file. Where the compiler is missing, each case that needs
rem the stand-in says so and fails.
rem
rem First three premises: what cmd.exe does that the two files rest on. Then the seven cases of
rem docs/reviews_2026-12-06/phase2.md, findings I5 and I6 (godot_folder, not_imported, no_log, perf_cut),
rem script_error, from the plan's ruling that a script error is never a success, and stale_copy and
rem stale_report, findings 7.2 and 7.3 of docs/reviews_2026-12-06/deferred.md (an old file that cannot go).
rem Prints one line each, BAT TEST name: what was checked, ending in ok or FAILED; then BAT TEST all.
rem Ends with 0 when all ten are ok.

rem A variable named ERRORLEVEL would hide the real one (Microsoft's page on "if").
set "ERRORLEVEL="
set "ROOT=%~dp0..\..\"
set "EXE=Godot_v4.7.2-stable_win64.exe"
rem Windows' own find, by its full name: another program called find can come first on the PATH.
set "FIND=%SystemRoot%\System32\find.exe"
rem The C# compiler of .NET Framework 4, 64-bit first, then 32-bit.
set "CSC=%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" set "CSC=%SystemRoot%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
rem The two files' success texts. No case may print them.
set "PLAY_OK=The play log and the flagged pictures are in"
set "PERF_OK=perf_test.bat: ok."
rem play.bat and perf_test.bat do not wait for a key when this is set.
set "ASHROOT_NO_PAUSE=1"
set "FAILS=0"
set "RESULT=1"
if not defined TEMP goto :no_temp
set "W=%TEMP%\ashroot_bat_test"
if exist "%W%" rd /s /q "%W%"
mkdir "%W%"
echo The scratch folder is "%W%". It is left there to be looked at.
call :make_standin

call :premise_folder_test
call :premise_start_exit_code
call :premise_find_hyphen
call :godot_folder
call :not_imported
call :no_log
call :perf_cut
call :script_error
call :stale_copy
call :stale_report

if "%FAILS%"=="0" echo BAT TEST all: 10 cases, 0 failed -^> ok
if not "%FAILS%"=="0" echo BAT TEST all: 10 cases, %FAILS% failed -^> FAILED
if "%FAILS%"=="0" set "RESULT=0"
goto :end

:no_temp
echo BAT TEST all: TEMP is not set, so there is no scratch folder and nothing was tested -^> FAILED
goto :end

:end
pause
exit /b %RESULT%

:make_standin
rem Writes fake_godot.cs and compiles it to STANDIN. Its every line holds an even number of quotes, so that
rem the redirection at the end of each echo stays outside them, and no angle bracket, bar or ampersand.
set "SRC=%W%\fake_godot.cs"
set "STANDIN=%W%\fake_godot.exe"
echo using System; > "%SRC%"
echo using System.IO; >> "%SRC%"
echo class FakeGodot >> "%SRC%"
echo { >> "%SRC%"
echo     static int Main(string[] args) >> "%SRC%"
echo     { >> "%SRC%"
echo         string c = Environment.GetEnvironmentVariable("FAKE_CASE"); >> "%SRC%"
echo         File.WriteAllText(Path.Combine(c, "godot_ran.txt"), "ran"); >> "%SRC%"
echo         string log = Path.Combine(c, "log.txt"); >> "%SRC%"
echo         int k = Array.IndexOf(args, "--log-file"); >> "%SRC%"
echo         if (File.Exists(log)) if (k != -1) if (k + 1 != args.Length) File.Copy(log, args[k + 1], true); >> "%SRC%"
echo         string grow = Environment.GetEnvironmentVariable("FAKE_PLAYLOG"); >> "%SRC%"
echo         if (grow != null) File.AppendAllText(grow, "{}" + Environment.NewLine); >> "%SRC%"
echo         return 0; >> "%SRC%"
echo     } >> "%SRC%"
echo } >> "%SRC%"
rem No compiler: no stand-in. The cases that need it then say so.
if not exist "%CSC%" echo No C# compiler at "%CSC%": the cases that need a stand-in for Godot will fail.
if not exist "%CSC%" exit /b 0
"%CSC%" /nologo /out:"%STANDIN%" "%SRC%" > "%W%\fake_godot_build.txt" 2>&1
if not exist "%STANDIN%" echo The stand-in did not compile: see "%W%\fake_godot_build.txt".
exit /b 0

:no_standin
rem Prints the line of a case, named first, that cannot run without the stand-in for Godot.
set /a FAILS+=1
echo BAT TEST %~1: no stand-in for Godot could be built -^> FAILED
exit /b 0

:premise_folder_test
rem play.bat and perf_test.bat take a name with a backslash at its end to exist only when it is a folder.
rem Review "try on Windows" item 1: true for the Windows folder, false for cmd.exe, which ComSpec names and
rem every Windows has (finding 7.7). The test that cmd.exe is there comes last, so that its reason is the one shown.
set "BAD="
if exist "%ComSpec%\" set "BAD=a file with a backslash after its name was taken for a folder"
if not exist "%SystemRoot%\" set "BAD=a folder with a backslash after its name was not found"
if not exist "%ComSpec%" set "BAD=ComSpec names no file to test with: %ComSpec%"
call :verdict premise_folder_test "a backslash after a name finds the folder and not the file"
exit /b 0

:premise_start_exit_code
rem The two files read Godot's exit code on the line after start /wait. Review item 2: start /wait of a
rem program that ends with 7 must leave 7. cmd /c exit 0 first, so that an earlier 7 cannot pass for it.
set "BAD="
cmd /c exit 0
start "" /wait cmd /c exit 7
set "CODE=%errorlevel%"
if not "%CODE%"=="7" set "BAD=start /wait left code %CODE%, not 7"
call :verdict premise_start_exit_code "start /wait passed on the program's exit code 7"
exit /b 0

:premise_find_hyphen
rem perf_test.bat looks with find for its verdict's ending, a text that begins with a hyphen. Item 3: find must
rem take it as text, not as an option, and end with 0 when the file holds it.
set "BAD="
echo PERF TEST all -^> ok > "%W%\hyphen.txt"
"%FIND%" "-> ok" "%W%\hyphen.txt" > nul
if errorlevel 1 set "BAD=find did not find a text that begins with a hyphen"
call :verdict premise_find_hyphen "find found a text that begins with a hyphen and ended with 0"
exit /b 0

:godot_folder
rem I5: Windows' "Extract All" on the Godot zip makes a folder named like the .exe, with the .exe inside.
rem Put beside the project folder, the folder must not be taken for Godot: the .exe inside it must be, and
rem it must run. The stand-in is put there as that .exe; the project is imported. An empty folder stands in
rem for APPDATA, so that the owner's own play log is not read.
call :project godot_folder imported
if not exist "%STANDIN%" call :no_standin godot_folder
if not exist "%STANDIN%" exit /b 0
mkdir "%C%\%EXE%"
copy /y "%STANDIN%" "%C%\%EXE%\%EXE%" > nul
set "BAD="
set "APPDATA_KEPT=%APPDATA%"
set "APPDATA=%C%\appdata"
mkdir "%C%\appdata"
call "%P%\play.bat" < nul > "%C%\out_play.txt" 2>&1
set "APPDATA=%APPDATA_KEPT%"
if not exist "%C%\godot_ran.txt" set "BAD=play.bat did not start the .exe inside the folder"
if exist "%C%\godot_ran.txt" del "%C%\godot_ran.txt"
call "%P%\perf_test.bat" < nul > "%C%\out_perf.txt" 2>&1
if not exist "%C%\godot_ran.txt" set "BAD=perf_test.bat did not start the .exe inside the folder"
call :has "%C%\out_play.txt" "%EXE%\%EXE%" "play.bat did not take the .exe inside the folder"
call :lacks "%C%\out_play.txt" "%PLAY_OK%" "play.bat printed its success text"
call :has "%C%\out_perf.txt" "%EXE%\%EXE%" "perf_test.bat did not take the .exe inside the folder"
call :lacks "%C%\out_perf.txt" "%PERF_OK%" "perf_test.bat printed its success text"
call :verdict godot_folder "both files took the .exe inside the folder named like it, and started it"
exit /b 0

:not_imported
rem I6: a copy without .godot\global_script_class_cache.cfg was never imported. Both files must say so and
rem start nothing. The stand-in is dragged onto them.
call :project not_imported
if not exist "%STANDIN%" call :no_standin not_imported
if not exist "%STANDIN%" exit /b 0
call "%P%\play.bat" "%STANDIN%" < nul > "%C%\out_play.txt" 2>&1
call "%P%\perf_test.bat" "%STANDIN%" < nul > "%C%\out_perf.txt" 2>&1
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
if not exist "%STANDIN%" call :no_standin no_log
if not exist "%STANDIN%" exit /b 0
set "APPDATA_KEPT=%APPDATA%"
set "APPDATA=%C%\appdata"
mkdir "%C%\appdata"
call "%P%\play.bat" "%STANDIN%" < nul > "%C%\out_play.txt" 2>&1
set "APPDATA=%APPDATA_KEPT%"
call "%P%\perf_test.bat" "%STANDIN%" < nul > "%C%\out_perf.txt" 2>&1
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
if not exist "%STANDIN%" call :no_standin perf_cut
if not exist "%STANDIN%" exit /b 0
echo [AT]    1.0 PERF setup: test card, 1920x1080, quality 2, made by bat_test > "%C%\log.txt"
echo [AT]    9.0 PERF TEST town: 1 triangles (cap 19000000), 1 MB (cap 2048), 60 fps (floor 50) -^> ok >> "%C%\log.txt"
call "%P%\perf_test.bat" "%STANDIN%" < nul > "%C%\out_perf.txt" 2>&1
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
if not exist "%STANDIN%" call :no_standin script_error
if not exist "%STANDIN%" exit /b 0
echo [AT]    1.0 PERF setup: test card, 1920x1080, quality 2, made by bat_test > "%C%\log.txt"
echo SCRIPT ERROR: made by bat_test >> "%C%\log.txt"
echo [AT]   15.1 PERF TEST all: 7 places, 0 over budget -^> ok >> "%C%\log.txt"
call "%P%\perf_test.bat" "%STANDIN%" < nul > "%C%\out_perf.txt" 2>&1
set "BAD="
call :has "%C%\out_perf.txt" "script errors in this run: 1." "perf_test.bat did not count the script error"
call :has "%P%\perf_report.txt" "script errors in this run: 1." "perf_report.txt does not count the script error"
call :has "%C%\out_perf.txt" "the game's verdict is ok" "perf_test.bat did not tell the game's verdict"
call :lacks "%C%\out_perf.txt" "%PERF_OK%" "perf_test.bat printed its success text"
call :verdict script_error "perf_test.bat counted the script error, told the verdict, and did not say ok"
exit /b 0

:stale_copy
rem 7.2: playlogs\ holds the copy of an earlier game's play log, and it cannot be replaced: it is read-only.
rem Godot runs, the play log grows and Godot ends with 0, so only the failed copy is wrong. play.bat must say
rem the copy failed, must not print its success text over the old copy, and must end with 1.
call :project stale_copy imported
if not exist "%STANDIN%" call :no_standin stale_copy
if not exist "%STANDIN%" exit /b 0
set "APPDATA_KEPT=%APPDATA%"
set "APPDATA=%C%\appdata"
mkdir "%C%\appdata\Godot\app_userdata\ASHROOT"
echo {} > "%C%\appdata\Godot\app_userdata\ASHROOT\ashroot_playlog.jsonl"
set "FAKE_PLAYLOG=%C%\appdata\Godot\app_userdata\ASHROOT\ashroot_playlog.jsonl"
mkdir "%P%\playlogs"
echo {} > "%P%\playlogs\ashroot_playlog.jsonl"
attrib +r "%P%\playlogs\ashroot_playlog.jsonl"
call "%P%\play.bat" "%STANDIN%" < nul > "%C%\out_play.txt" 2>&1
set "CODE=%errorlevel%"
set "APPDATA=%APPDATA_KEPT%"
set "FAKE_PLAYLOG="
attrib -r "%P%\playlogs\ashroot_playlog.jsonl"
set "BAD="
call :has "%C%\out_play.txt" "The play log could not be copied" "play.bat did not say the copy failed"
call :lacks "%C%\out_play.txt" "%PLAY_OK%" "play.bat printed its success text over the old copy"
if not "%CODE%"=="1" set "BAD=play.bat ended with %CODE%, not 1"
if not exist "%C%\godot_ran.txt" set "BAD=the stand-in for Godot was never started"
call :verdict stale_copy "play.bat said the copy failed, kept quiet about success, and ended with 1"
exit /b 0

:stale_report
rem 7.3: an earlier run's perf_report.txt, with an ok line in it, cannot be deleted: it is read-only.
rem perf_test.bat must say so, start nothing, not show the old report, and end with 1.
call :project stale_report imported
if not exist "%STANDIN%" call :no_standin stale_report
if not exist "%STANDIN%" exit /b 0
echo %PERF_OK% An earlier run, made by bat_test > "%P%\perf_report.txt"
attrib +r "%P%\perf_report.txt"
call "%P%\perf_test.bat" "%STANDIN%" < nul > "%C%\out_perf.txt" 2>&1
set "CODE=%errorlevel%"
attrib -r "%P%\perf_report.txt"
set "BAD="
call :has "%C%\out_perf.txt" "could not be deleted" "perf_test.bat did not say the old report could not be deleted"
call :lacks "%C%\out_perf.txt" "%PERF_OK%" "perf_test.bat showed the old report's ok line"
if not "%CODE%"=="1" set "BAD=perf_test.bat ended with %CODE%, not 1"
if exist "%C%\godot_ran.txt" set "BAD=Godot was started all the same"
call :verdict stale_report "perf_test.bat said the old report could not be deleted, ran nothing, ended with 1"
exit /b 0

:project
rem Makes the stand-in project folder for one case: C is the case's folder, P the project folder in it,
rem named with a space and brackets. FAKE_CASE tells the stand-in for Godot where C is. The first argument is
rem the case's name. With a second argument, imported, the project also gets
rem .godot\global_script_class_cache.cfg, as an imported copy has.
set "C=%W%\%~1"
set "P=%C%\ASHROOT (a b)"
set "FAKE_CASE=%C%"
mkdir "%P%"
copy /y "%ROOT%play.bat" "%P%\" > nul
copy /y "%ROOT%perf_test.bat" "%P%\" > nul
if "%~2"=="imported" mkdir "%P%\.godot"
if "%~2"=="imported" type nul > "%P%\.godot\global_script_class_cache.cfg"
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
