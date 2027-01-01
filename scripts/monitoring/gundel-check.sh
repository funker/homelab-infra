#!/bin/sh
# Prüft den Reserve-Traefik auf gundel und meldet Erfolg an Uptime Kuma. Läuft
# auf tick, weil Uptime Kuma (oracleolaf) keinen Weg ins LAN zu gundel hat.
set -eu
SERVER=10.1.1.33
curl -fsS -m 10 -o /dev/null "http://$SERVER:8081/ping"
curl -fsS -m 10 -o /dev/null --resolve "tick.webdesjan.de:443:$SERVER" https://tick.webdesjan.de/
curl -fsS -m 20 -o /dev/null "$(cat /etc/homelab-monitoring/gundel.url)?status=up&msg=OK"
