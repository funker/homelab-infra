#!/bin/bash
# Prüft den Syslog-Server auf dussel und meldet Erfolg an Uptime Kuma. Läuft
# auf tick, weil Uptime Kuma (oracleolaf) keinen Weg ins LAN zu dussel hat.
set -eu
SERVER=10.1.1.75
curl -fsS -m 10 -o /dev/null "http://$SERVER:9428/health"
timeout 5 bash -c "exec 3<>/dev/tcp/$SERVER/514"
curl -fsS -m 20 -o /dev/null "$(cat /etc/homelab-monitoring/dussel.url)?status=up&msg=OK"
