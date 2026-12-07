@echo off
setlocal
rem ASHROOT: play.
rem Double-click this file, or drag a Godot 4.7.2 .exe onto it.
rem When the game closes, the play log and the pictures flagged with F9 are copied into playlogs\ in this
rem folder, so they can be read without anyone having to describe what happened.
rem Instead of the success text it says what went wrong: Godot not found, a copy never imported, no play log,
rem a play log that did not grow, a copy that failed, or Godot ending with an error code.
rem It has never run on Windows. tools\ci\bat_test.bat tests it there; tools/ci/bat_check.py checks its line ends.

rem A variable named ERRORLEVEL would hide Godot's exit code below (Microsoft's page on "if").
set "ERRORLEVEL="
set "HERE=%~dp0"
set "EXE=Godot_v4.7.2-stable_win64.exe"
set "DATA=%APPDATA%\Godot\app_userdata\ASHROOT"
set "LOG=%DATA%\ashroot_playlog.jsonl"
set "COPY=%HERE%playlogs\ashroot_playlog.jsonl"
rem what this file ends with: 0 only when everything went right
set "RESULT=1"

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

rem The play log's size before the game, to tell afterwards whether the game wrote to it.
set "SIZE_BEFORE=0"
if exist "%LOG%" for %%F in ("%LOG%") do set "SIZE_BEFORE=%%~zF"

echo Starting ASHROOT. This window waits until the game closes.
start "" /wait "%GODOT%" --path "%HERE%."
rem Godot's exit code, read on the very next line: start /wait passes it on.
set "CODE=%errorlevel%"
echo.

rem No play log at all: the game never wrote one, so there is nothing to copy.
if not exist "%LOG%" goto :no_log
set "SIZE_AFTER=0"
for %%F in ("%LOG%") do set "SIZE_AFTER=%%~zF"

if not exist "%HERE%playlogs" mkdir "%HERE%playlogs"
rem an empty .gdignore keeps Godot from importing the pictures as game textures
if not exist "%HERE%playlogs\.gdignore" type nul > "%HERE%playlogs\.gdignore"
rem copy ends with 1 when it could not write the copy, read on the very next line. An older copy can still be
rem there then (finding 7.2), so whether a copy exists says nothing. The log itself stays in Godot's folder.
copy /y "%LOG%" "%COPY%" > nul
if errorlevel 1 goto :not_copied
if exist "%DATA%\flags\*.png" xcopy /y /q /i "%DATA%\flags\*.png" "%HERE%playlogs\flags\" > nul

rem BAD becomes 1 when something went wrong that still left a play log to copy.
set "BAD=0"
rem The log is as long as before the game: the game wrote nothing to it this time.
if "%SIZE_AFTER%"=="%SIZE_BEFORE%" set "BAD=1"
if "%SIZE_AFTER%"=="%SIZE_BEFORE%" echo The play log did not grow: the game wrote nothing to it this time.
rem Godot ended with an error code: the game may have crashed.
if not "%CODE%"=="0" set "BAD=1"
if not "%CODE%"=="0" echo Godot ended with code %CODE%, not 0: the game may have crashed.
if "%BAD%"=="1" echo What there is was copied into "%HERE%playlogs" all the same.
if "%BAD%"=="1" goto :end

echo The play log and the flagged pictures are in "%HERE%playlogs".
set "RESULT=0"
goto :end

:no_godot
echo Godot 4.7.2 was not found.
echo Drag Godot_v4.7.2-stable_win64.exe onto this file, or put it beside the ASHROOT folder.
goto :end

:not_imported
echo This copy of ASHROOT was never imported, so the game would not find its own scripts.
echo The file "%HERE%.godot\global_script_class_cache.cfg" is missing. Nothing was started.
echo Import it once, as the section "Run it" of README.md says: if this folder is a git clone, first run
echo tools\get_models.bat to get the 3D models. Then open the project once in the Godot editor, wait until it
echo has finished importing, and close it. Then start this file again.
goto :end

:no_log
echo The game wrote no play log: "%LOG%" does not exist. Nothing was copied.
echo Godot ended with code %CODE%. If no game window opened, check that "%GODOT%" is Godot 4.7.2.
goto :end

:not_copied
echo The play log could not be copied into "%HERE%playlogs", nor the flagged pictures. Both are still in "%DATA%".
if exist "%COPY%" echo The play log already in "%HERE%playlogs" is not this game's whole play log.
goto :end

:end
echo This window can be closed.
rem tools\ci\bat_test.bat sets ASHROOT_NO_PAUSE, so that there this file does not wait for a key.
if not defined ASHROOT_NO_PAUSE pause
exit /b %RESULT%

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
