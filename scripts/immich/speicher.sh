#!/usr/bin/env bash
# Legt Originale (upload, library) und Datenbank-Dumps (backups) von Immich auf die NAS.
# Vorschaubilder, umgerechnete Videos und die Datenbank bleiben lokal.
# In dorette als root, nach nas-mounts.sh. Mehrfach ausführbar.
# Ohne NAS zeigen die Links ins Leere: Immich startet nicht und schreibt nichts lokal.
set -euo pipefail

NAS=/mnt/nas1/immich
LOCAL=/opt/immich/upload
grep -q " $NAS " /proc/mounts || { echo "$NAS ist nicht eingehängt." >&2; exit 1; }

systemctl stop immich-web immich-ml
for dir in upload library backups; do
  [ -L "$LOCAL/$dir" ] && continue
  mkdir -p "$NAS/$dir"
  cp -R "$LOCAL/$dir/." "$NAS/$dir/"
  rm -rf "${LOCAL:?}/$dir"
  ln -s "$NAS/$dir" "$LOCAL/$dir"
done
systemctl start immich-ml immich-web
