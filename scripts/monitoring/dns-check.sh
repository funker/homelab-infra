#!/bin/sh
# Fragt den Pi-hole und meldet Erfolg an Uptime Kuma. Läuft auf tick, weil
# Uptime Kuma (oracleolaf) keinen Weg ins LAN zum Pi-hole hat.
set -eu
SERVER=10.1.1.248
NAME=example.com
dig +short +time=3 +tries=2 "@$SERVER" "$NAME" A | grep -Eq '^([0-9]+\.){3}[0-9]+$'
curl -fsS -m 20 -o /dev/null "$(cat /etc/homelab-monitoring/dns.url)?status=up&msg=OK"
