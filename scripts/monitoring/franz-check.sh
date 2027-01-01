#!/bin/bash
# Prüft VERT auf franz und meldet Erfolg an Uptime Kuma. Läuft auf tick, weil
# Uptime Kuma (oracleolaf) keinen Weg ins LAN zu franz hat.
set -eu
# -k: selbstsigniertes Zertifikat. Ohne die COEP-Kopfzeile läuft VERT nicht richtig.
curl -fsSk -m 10 -D - -o /dev/null "https://10.1.1.76/" | grep -qi '^cross-origin-embedder-policy:'
curl -fsS -m 20 -o /dev/null "$(cat /etc/homelab-monitoring/franz.url)?status=up&msg=OK"
