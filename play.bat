@echo off
setlocal
rem ASHROOT: play.
rem Double-click this file, or drag a Godot 4.7.2 .exe onto it.
rem When the game closes, the play log and the pictures flagged with F9 are copied into playlogs\ in this
rem folder, so they can be read without anyone having to describe what happened.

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

echo Starting ASHROOT with "%GODOT%"
start "" /wait "%GODOT%" --path "%HERE%."

set "DATA=%APPDATA%\Godot\app_userdata\ASHROOT"
if not exist "%HERE%playlogs" mkdir "%HERE%playlogs"
rem an empty .gdignore keeps Godot from importing the pictures as game textures
if not exist "%HERE%playlogs\.gdignore" type nul > "%HERE%playlogs\.gdignore"
if exist "%DATA%\ashroot_playlog.jsonl" copy /y "%DATA%\ashroot_playlog.jsonl" "%HERE%playlogs\" > nul
if exist "%DATA%\flags\*.png" xcopy /y /q /i "%DATA%\flags\*.png" "%HERE%playlogs\flags\" > nul
echo.
echo The play log and the flagged pictures are in "%HERE%playlogs".
echo This window can be closed.
pause
