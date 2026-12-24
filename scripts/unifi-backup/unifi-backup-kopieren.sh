#!/usr/bin/env bash
# Kopiert die UniFi-Backups aus donald (CT 10066) auf die Synology 10.1.1.241.
# Läuft auf dem Proxmox-Node des Containers (trick), dort ist die Freigabe
# "backup" schon als Storage synology-backup eingebunden. Rotation: von den Autobackups bleiben je Art die BEHALTEN neuesten.
# Manuell erstellte .unf und alles außerhalb von UniFi-donald bleiben unberührt.
set -euo pipefail

QUELLE=${QUELLE:-/ssd-fast/subvol-10066-disk-0/home/uosserver/.local/share/containers/storage/volumes/uosserver_data/_data}
FREIGABE=${FREIGABE:-/mnt/pve/synology-backup}
ZIEL=$FREIGABE/UniFi-donald
BEHALTEN=12

# Je Art: Ordner unterhalb von QUELLE und ZIEL, Dateimuster
ARTEN=(
  "unifi/data/backup/autobackup:autobackup_*.unf"
  "unifi-core/backups:*.unifi"
)

[ -n "${OHNE_MOUNTPRUEFUNG:-}" ] || mountpoint -q "$FREIGABE" || { echo "$FREIGABE ist nicht eingebunden" >&2; exit 1; }
[ -d "$QUELLE/unifi/data/backup" ] || { echo "Backup-Ordner in donald fehlt: $QUELLE" >&2; exit 1; }

# Dateien eines Ordners, neueste zuerst (nur diese Ebene, keine Links)
neueste() {
  [ -d "$1" ] || return 0
  find "$1" -maxdepth 1 -type f -name "$2" -printf '%T@\t%p\n' | sort -rn | cut -f2-
}

kopiert=0
kopiere() {
  local datei=$1 nach="$ZIEL/${1#"$QUELLE"/}"
  # Schon da und nicht älter: nichts tun.
  if [ -e "$nach" ] && [ ! "$datei" -nt "$nach" ]; then return 0; fi
  mkdir -p "$(dirname "$nach")"
  cp --preserve=timestamps "$datei" "$nach.teil"
  cmp -s "$datei" "$nach.teil" || { echo "Kopie fehlerhaft: $nach" >&2; exit 1; }
  mv "$nach.teil" "$nach"
  kopiert=$((kopiert + 1))
}

# Manuell erstellte Backups: immer kopieren
while IFS= read -r datei; do kopiere "$datei"; done < <(neueste "$QUELLE/unifi/data/backup" '*.unf')

geloescht=0
for art in "${ARTEN[@]}"; do
  ordner=${art%%:*} muster=${art#*:}
  # Nur die neuesten kopieren, sonst käme Gelöschtes beim nächsten Lauf zurück
  while IFS= read -r datei; do kopiere "$datei"; done < <(neueste "$QUELLE/$ordner" "$muster" | head -n "$BEHALTEN")
  while IFS= read -r datei; do
    rm -- "$datei"
    geloescht=$((geloescht + 1))
  done < <(neueste "$ZIEL/$ordner" "$muster" | tail -n "+$((BEHALTEN + 1))")
done

echo "$kopiert Datei(en) nach $ZIEL kopiert, $geloescht alte gelöscht"
