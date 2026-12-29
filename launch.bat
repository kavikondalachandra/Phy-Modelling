@echo off
setlocal
echo ============================================================
echo    PHYSICS MODELLING LAB LAUNCHER
echo    Concept ^& Design by K.S.Chandra 2026
echo    Contact: kavikondalaschandra@gmail.com
echo ============================================================
echo.
cd /d "%~dp0"

where python >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo Error: Python was not found in PATH. Please install Python 3.9+ to continue.
    pause
    exit /b 1
)

python launch.py %*

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo Application exited with an error code (%ERRORLEVEL%).
    pause
)
