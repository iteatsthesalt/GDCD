@echo off
rem Fetch the game's 3D models into this checkout (Windows).
rem
rem The models (assets\chars\*.glb and assets\props\*.glb, about 1.5 GB) are not on the branch "main": they live
rem on the branch "models" of the same repository. Run this once after cloning, BEFORE opening the project in
rem Godot. Needs git; tar.exe is part of Windows 10 and later. About 3 GB of free disk.
rem This file has never been run on Windows: it was written on Linux beside tools/get_models.sh, which was.
setlocal
cd /d "%~dp0.."
git fetch --depth 1 origin models
if errorlevel 1 goto failed
git archive FETCH_HEAD assets | tar -xf -
if errorlevel 1 goto failed
if not exist "assets\chars\nightfox.glb" goto failed
echo.
echo The models are in assets\chars and assets\props.
echo Now open project.godot in Godot 4.7.2 once and wait for the import to finish.
goto end
:failed
echo.
echo The models could not be fetched. Is this folder a git clone of the repository, and is git installed?
:end
pause
endlocal
