# Lokales PocketBase starten — für Smoke-Tests gegen localhost:8090.
# Migrations + Hooks werden vor jedem Start aus dem Parent-Verzeichnis
# in pb_data_local/ gespiegelt, damit lokaler Stand immer mit Production
# synchron bleibt.

$ErrorActionPreference = "Stop"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Parent = Split-Path -Parent $Here

# 1. pocketbase.exe muss existieren
$Exe = Join-Path $Here "pocketbase.exe"
if (-Not (Test-Path $Exe)) {
    Write-Host "❌ pocketbase.exe fehlt in $Here" -ForegroundColor Red
    Write-Host "   → Siehe README.md, Schritt 1 (Download von github.com/pocketbase/pocketbase/releases)" -ForegroundColor Yellow
    exit 1
}

# 2. Datenverzeichnis + Subdirs
$DataDir = Join-Path $Here "pb_data_local"
$LocalMigrations = Join-Path $DataDir "pb_migrations"
$LocalHooks = Join-Path $DataDir "pb_hooks"
New-Item -ItemType Directory -Force -Path $LocalMigrations | Out-Null
New-Item -ItemType Directory -Force -Path $LocalHooks | Out-Null

# 3. Migrations + Hooks aus Parent kopieren (überschreibt — Production ist Source of Truth)
$SrcMigrations = Join-Path $Parent "pb_migrations"
$SrcHooks = Join-Path $Parent "pb_hooks"
Copy-Item -Path "$SrcMigrations\*" -Destination $LocalMigrations -Force
Copy-Item -Path "$SrcHooks\*" -Destination $LocalHooks -Force

Write-Host ""
Write-Host "Migrations + Hooks aus Production-Setup synchronisiert" -ForegroundColor Green
Write-Host "Starte PocketBase auf http://localhost:8090 ..." -ForegroundColor Cyan
Write-Host "(Ctrl+C zum Stoppen)" -ForegroundColor DarkGray
Write-Host ""

# 4. Server starten — Datenverzeichnis explizit, damit es vom .exe-Pfad entkoppelt ist
& $Exe serve `
    --http "127.0.0.1:8090" `
    --dir $DataDir `
    --migrationsDir $LocalMigrations `
    --hooksDir $LocalHooks
