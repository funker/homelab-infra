#!/bin/bash
# Trägt den Scanner ein und meldet sich bei ihm als Scan-Ziel an.
set -eu
: "${SCANNER_IP:?}" "${SCANNER_MODEL:?}" "${SKEY_USER:=Paperless}"

brsaneconfig4 -r drucker >/dev/null 2>&1 || true
brsaneconfig4 -a name=drucker model="$SCANNER_MODEL" ip="$SCANNER_IP"

# Alle vier Ziele am Gerät (Datei, Bild, OCR, E-Mail) machen dasselbe
cat > /opt/brother/scanner/brscan-skey/brscan-skey.config <<CFG
password=
IMAGE="bash /usr/local/bin/scan.sh"
OCR="bash /usr/local/bin/scan.sh"
EMAIL="bash /usr/local/bin/scan.sh"
FILE="bash /usr/local/bin/scan.sh"
user=$SKEY_USER
SEMID=b
CFG

# Die Umgebung kommt bei den Scan-Skripten nicht sicher an
echo "SCANNER_IP=$SCANNER_IP" > /tmp/scan.env

# Taste am Drucker und Fernbedienung (MQTT) nebeneinander; endet einer, startet
# Docker den Container neu
/opt/brother/scanner/brscan-skey/brscan-skey-exe -f &
python3 -u /usr/local/bin/remote.py &
wait -n
exit 1
