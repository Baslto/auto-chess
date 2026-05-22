#!/usr/bin/env bash
# Auto-Chess PocketBase Bootstrap — läuft EINMAL auf einem frischen Hetzner-VPS
# (Ubuntu 24.04 LTS). Wird als root ausgeführt.
#
# Vorab im Repo: 'auto-chess.de' durch echte Domain ersetzen.
set -euo pipefail

# ─── Konfiguration ────────────────────────────────────────────────────────────

PB_VERSION="0.38.0"   # v0.23+ API — Migrations + Hooks im Repo passen
PB_USER="pocketbase"
PB_HOME="/opt/pocketbase"
PB_DATA_DIR="/var/lib/pocketbase/pb_data"
PB_MIGRATIONS_DIR="/var/lib/pocketbase/pb_migrations"
PB_HOOKS_DIR="/var/lib/pocketbase/pb_hooks"
PB_PORT="8090"
DOMAIN="auto-chess.de"

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

log() { echo -e "\n\033[1;32m▶ $*\033[0m"; }

if [[ "$EUID" -ne 0 ]]; then
    echo "Bitte als root ausführen." >&2
    exit 1
fi

# ─── 1. System updaten + Firewall ─────────────────────────────────────────────

log "System-Update"
apt-get update -qq
apt-get upgrade -y -qq

log "Firewall (ufw)"
apt-get install -y -qq ufw
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# ─── 2. Caddy installieren (für TLS + Reverse Proxy) ──────────────────────────

log "Caddy installieren"
apt-get install -y -qq debian-keyring debian-archive-keyring apt-transport-https curl
curl -fsSL https://dl.cloudsmith.io/public/caddy/stable/gpg.key | \
    gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
curl -fsSL https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt | \
    tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
apt-get update -qq
apt-get install -y -qq caddy

# ─── 3. Pocketbase-User + Verzeichnisse ───────────────────────────────────────

log "Service-User '$PB_USER' anlegen"
if ! id "$PB_USER" &>/dev/null; then
    useradd --system --home "$PB_HOME" --shell /usr/sbin/nologin "$PB_USER"
fi
mkdir -p "$PB_HOME" "$PB_DATA_DIR" "$PB_MIGRATIONS_DIR" "$PB_HOOKS_DIR"

# ─── 4. PocketBase-Binary holen ───────────────────────────────────────────────

log "PocketBase v$PB_VERSION herunterladen"
cd "$PB_HOME"
PB_ZIP="pocketbase_${PB_VERSION}_linux_amd64.zip"
PB_URL="https://github.com/pocketbase/pocketbase/releases/download/v${PB_VERSION}/${PB_ZIP}"

if [[ ! -x "$PB_HOME/pocketbase" ]]; then
    apt-get install -y -qq unzip wget
    wget -q "$PB_URL" -O "$PB_ZIP"
    unzip -o "$PB_ZIP"
    rm "$PB_ZIP" CHANGELOG.md LICENSE.md 2>/dev/null || true
    chmod +x pocketbase
fi

# ─── 5. Migrations + Hooks kopieren ───────────────────────────────────────────

log "Migrations + Hooks installieren"
cp -r "$SCRIPT_DIR/pb_migrations/." "$PB_MIGRATIONS_DIR/"
cp -r "$SCRIPT_DIR/pb_hooks/." "$PB_HOOKS_DIR/"

chown -R "$PB_USER:$PB_USER" "$PB_HOME" /var/lib/pocketbase

# ─── 6. systemd-Unit installieren ─────────────────────────────────────────────

log "systemd-Unit installieren"
cp "$SCRIPT_DIR/systemd/pocketbase.service" /etc/systemd/system/pocketbase.service
systemctl daemon-reload
systemctl enable pocketbase

# ─── 7. Caddyfile installieren ────────────────────────────────────────────────

log "Caddyfile installieren"
cp "$SCRIPT_DIR/Caddyfile" /etc/caddy/Caddyfile
systemctl reload caddy

# ─── 8. Services starten ──────────────────────────────────────────────────────

log "PocketBase + Caddy starten"
systemctl start pocketbase
sleep 2
systemctl restart caddy

# ─── 9. Status-Check ──────────────────────────────────────────────────────────

log "Status"
systemctl --no-pager status pocketbase | head -n 5
systemctl --no-pager status caddy | head -n 5

cat <<EOF

────────────────────────────────────────────────────────────────────
Setup fertig.

Nächste Schritte:
  1. Admin-User anlegen (v0.23+):
     sudo -u $PB_USER $PB_HOME/pocketbase superuser create \\
         admin@$DOMAIN '<sicheres-Passwort>' \\
         --dir=$PB_DATA_DIR

  2. Admin-UI testen:
     https://$DOMAIN/_/

  3. Health-Check:
     curl https://$DOMAIN/api/health

Caddy holt das TLS-Zertifikat im Hintergrund — kann beim ersten Mal
30-60 Sekunden dauern. Bei Problemen:
     journalctl -u caddy -n 100
     journalctl -u pocketbase -n 100
────────────────────────────────────────────────────────────────────
EOF
