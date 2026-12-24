#!/bin/bash
# Läuft als root IM Gast. Aufruf: in-gast.sh check|apply
# Erwartet die Inhalte der beiden Dateien in DETECT_B64 und CONF_B64.
set -euo pipefail
modus=${1:-check}
command -v apt-get >/dev/null || { echo "ERGEBNIS kein-apt"; exit 0; }

# Fremde Proxy-Einstellungen (z. B. von community-scripts)
fremd=$(grep -lEi '^[^/#]*Acquire::https?::Proxy' /etc/apt/apt.conf /etc/apt/apt.conf.d/* 2>/dev/null \
  | grep -vE '02-homelab-apt-proxy|\.disabled$' || true)
for f in $fremd; do echo "vorhanden: $f: $(grep -Ei 'Proxy' "$f" | tr '\n' ' ')"; done

if [ "$modus" = check ]; then
  if [ -f /etc/apt/apt.conf.d/02-homelab-apt-proxy ]; then echo "ERGEBNIS eingerichtet"; else echo "ERGEBNIS fehlt"; fi
  exit 0
fi

for f in $fremd; do
  # apt.conf selbst nicht anfassen, nur melden
  [ "$f" = /etc/apt/apt.conf ] && { echo "ERGEBNIS apt.conf-von-Hand-prüfen"; exit 1; }
  mv "$f" "$f.disabled"
done
echo "$DETECT_B64" | base64 -d > /usr/local/bin/apt-proxy-detect
chmod 755 /usr/local/bin/apt-proxy-detect
echo "$CONF_B64" | base64 -d > /etc/apt/apt.conf.d/02-homelab-apt-proxy
chmod 644 /etc/apt/apt.conf.d/02-homelab-apt-proxy

weg=$(/usr/local/bin/apt-proxy-detect)
if apt-get update -o APT::Update::Error-Mode=any >/tmp/apt-proxy-update.log 2>&1; then
  echo "ERGEBNIS ok weg=$weg"
else
  tail -5 /tmp/apt-proxy-update.log
  echo "ERGEBNIS apt-update-fehler weg=$weg"
  exit 1
fi
