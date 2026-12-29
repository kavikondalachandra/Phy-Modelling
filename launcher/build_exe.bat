@echo off
setlocal
cd /d "%~dp0"
set "CSC=C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" (
    echo [ERROR] .NET Framework C# compiler not found at %CSC%
    exit /b 1
)
"%CSC%" /nologo /target:winexe /optimize+ /win32icon:app_icon.ico /out:"..\Physics Modelling Lab.exe" PhysicsModellingLauncher.cs
if %ERRORLEVEL% neq 0 (
    echo [ERROR] Failed to build Physics Modelling Lab.exe
    exit /b 1
)
echo [SUCCESS] Built "..\Physics Modelling Lab.exe"
