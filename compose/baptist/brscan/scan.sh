#!/bin/bash
# Von brscan-skey beim Tastendruck am Drucker aufgerufen: $1 = SANE-Gerät.
# Graustufen an Paperless; ist der Einzug leer, eine Seite vom Glas.
exec >>/proc/1/fd/1 2>&1
. /tmp/scan.env
export SCANNER_IP
cd /usr/local/bin && exec python3 -c 'import sys,scan; print("scan: Taste:", *scan.run("paperless", "gray", True, sys.argv[1]), flush=True)' "$1"
