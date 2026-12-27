#!/usr/bin/env bash
# Startet den MCP-Server für Uptime Kuma. Zugangsdaten stehen nur in ~/.homelab.env.
# Aus der Datei gehen nur die UPTIME_KUMA_*-Werte an den Server.
set -eu
# shellcheck disable=SC1091
. "$HOME/.homelab.env"
for v in "${!UPTIME_KUMA_@}"; do
  # Leere Zeilen nicht weitergeben
  if [ -n "${!v}" ]; then export "${v?}"; fi
done
export UPTIME_KUMA_URL="${UPTIME_KUMA_URL:-http://127.0.0.1:3001}"
export UPTIME_KUMA_TOOLSETS=monitors,maintenance
export PATH="$HOME/.local/opt/node/bin:$PATH"
exec "$HOME/.local/opt/mcp-uptime-kuma/node_modules/.bin/mcp-uptime-kuma"
