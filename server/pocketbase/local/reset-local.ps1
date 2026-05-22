# Setzt das lokale PocketBase-Datenverzeichnis zurück. Server vorher stoppen.
$ErrorActionPreference = "Stop"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$DataDir = Join-Path $Here "pb_data_local"

if (Test-Path $DataDir) {
    Remove-Item -Recurse -Force $DataDir
    Write-Host "Lokales Datenverzeichnis gelöscht." -ForegroundColor Green
} else {
    Write-Host "Lokales Datenverzeichnis existiert nicht — nichts zu löschen." -ForegroundColor Yellow
}

Write-Host "Beim nächsten run-local.ps1 wird alles neu aufgebaut." -ForegroundColor Cyan
