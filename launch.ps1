<# 
.SYNOPSIS
    Launch Physics Modelling Application (High Speed Engine)
    Concept & Design by K.S.Chandra 2026

.DESCRIPTION
    Starts the Physics Modelling web application using Python 3, Flask, NumPy, and Plotly.
#>

[CmdletBinding()]
param(
    [int]$Port = 8000,
    [switch]$Streamlit,
    [switch]$NoBrowser
)

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "   PHYSICS MODELLING LAB LAUNCHER" -ForegroundColor Cyan
Write-Host "   Concept & Design by K.S.Chandra 2026" -ForegroundColor Cyan
Write-Host "   Contact: kavikondalaschandra@gmail.com" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
Set-Location $scriptDir

# Check Python availability
$pythonCmd = Get-Command python -ErrorAction SilentlyContinue
if (-not $pythonCmd) {
    Write-Host "Error: Python executable not found in PATH." -ForegroundColor Red
    Write-Host "Please install Python 3.9+ to run Physics Modelling Lab." -ForegroundColor Yellow
    pause
    exit 1
}

# Check if port is occupied
$occupied = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
if ($occupied) {
    $procId = $occupied.OwningProcess[0]
    $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
    $pName = if ($proc) { $proc.ProcessName } else { "Unknown" }
    Write-Host "Notice: Port $Port is currently in use by PID $procId ($pName)." -ForegroundColor Yellow
    Write-Host "launch.py will automatically select the next free port." -ForegroundColor Yellow
}

Write-Host "Starting high-speed Python simulation engine..." -ForegroundColor Green

$launchArgs = @("launch.py", "--port", $Port)
if ($Streamlit) {
    $launchArgs += "--streamlit"
}
if ($NoBrowser) {
    $launchArgs += "--no-browser"
}

try {
    & python $launchArgs
} catch {
    Write-Host "Error running application: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
