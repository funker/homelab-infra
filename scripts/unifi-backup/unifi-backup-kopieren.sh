#!/usr/bin/env bash
# Kopiert die UniFi-Backups aus donald (CT 10066) auf die Synology 10.1.1.241.
# Läuft auf dem Proxmox-Node des Containers (trick), dort ist die Freigabe
# "backup" schon als Storage synology-backup eingebunden. Löscht nichts.
set -euo pipefail

QUELLE=/ssd-fast/subvol-10066-disk-0/home/uosserver/.local/share/containers/storage/volumes/uosserver_data/_data
FREIGABE=/mnt/pve/synology-backup
ZIEL=$FREIGABE/UniFi-donald

mountpoint -q "$FREIGABE" || { echo "$FREIGABE ist nicht eingebunden" >&2; exit 1; }
[ -d "$QUELLE/unifi/data/backup" ] || { echo "Backup-Ordner in donald fehlt: $QUELLE" >&2; exit 1; }

anzahl=0
while IFS= read -r -d '' datei; do
  nach="$ZIEL/${datei#"$QUELLE"/}"
  # Schon da und nicht älter: nichts tun.
  [ -e "$nach" ] && [ ! "$datei" -nt "$nach" ] && continue
  mkdir -p "$(dirname "$nach")"
  cp --preserve=timestamps "$datei" "$nach.teil"
  cmp -s "$datei" "$nach.teil" || { echo "Kopie fehlerhaft: $nach" >&2; exit 1; }
  mv "$nach.teil" "$nach"
  anzahl=$((anzahl + 1))
done < <(find "$QUELLE/unifi/data/backup" "$QUELLE/unifi-core/backups" -type f \( -name '*.unf' -o -name '*.unifi' \) -print0)

echo "$anzahl Datei(en) nach $ZIEL kopiert"
