@echo off
rem Starts the Rojo dev server for this project (port 34873, set in default.project.json).
rem In Studio: Plugins > Rojo > port 34873 > Connect. Close this window or press Ctrl+C to stop.

title Rojo serve - CarCardPackTycoon
cd /d "%~dp0"

where rojo >nul 2>nul
if errorlevel 1 (
    echo [ERROR] rojo not found. Install rokit, then run "rokit install" in this folder.
    pause
    exit /b 1
)

echo Starting Rojo on port 34873 ...
rojo serve default.project.json --port 34873

echo.
echo Rojo stopped (exit code %errorlevel%).
pause
