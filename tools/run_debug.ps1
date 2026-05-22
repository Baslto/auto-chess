# Launches auto-chess with verbose logging tee'd to a timestamped file.
# Usage: powershell -File tools\run_debug.ps1

$ErrorActionPreference = "Stop"

$proj = Split-Path -Parent $PSScriptRoot
$exe  = "C:\Users\tobia\Downloads\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64.exe"
$logDir = Join-Path $proj "logs"
$null = New-Item -ItemType Directory -Force $logDir
$ts   = Get-Date -Format "yyyyMMdd-HHmmss"
$log  = Join-Path $logDir "run-$ts.log"

Write-Host "Project : $proj"
Write-Host "Log file: $log"
Write-Host "Press Ctrl+C to abort. Closing the window saves the log."
Write-Host ""

& $exe --verbose --path $proj 2>&1 | Tee-Object -FilePath $log

Write-Host ""
Write-Host "Exit code: $LASTEXITCODE"
Write-Host "Saved log: $log"
Write-Host ""
Write-Host "Game state breadcrumbs:"
Write-Host "  %APPDATA%\Godot\app_userdata\auto-chess\crash_log.txt        (this run)"
Write-Host "  %APPDATA%\Godot\app_userdata\auto-chess\crash_log_prev.txt   (previous if it crashed)"
