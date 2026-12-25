#!/bin/bash
# Läuft auf track (per "ssh track sudo bash -s" von primus aus) und schreibt
# ein tar.zst der Konfiguration nach stdout. Auf der SD-Karte wird nichts
# angelegt: Hilfsdateien liegen im RAM unter /run.
set -euo pipefail

d=$(mktemp -d -p /run backup-track.XXXXXX)
trap 'rm -rf "$d"' EXIT
i=$d/backup-info
mkdir "$i"

dpkg --get-selections > "$i/pakete-alle.txt"
apt-mark showmanual > "$i/pakete-manuell.txt"
systemctl list-unit-files --state=enabled --no-pager > "$i/units-aktiv.txt"
sfdisk -d /dev/mmcblk0 > "$i/partitionen.sfdisk"
blkid > "$i/blkid.txt"
{ cat /etc/os-release; uname -a; } > "$i/system.txt"
ip -br address > "$i/netz.txt"
corosync-qnetd-tool -l > "$i/qnetd.txt" 2>&1 || true
usbip list -l > "$i/usb.txt" 2>&1 || true

pfade=()
for p in etc usr/local home root var/spool/cron var/lib/netbird var/lib/beszel-agent \
         mnt/pve/exchange/snippets usr/lib/systemd/system/usbip{d,-bind}.service boot/firmware/{config.txt,cmdline.txt,user-data,network-config,meta-data}; do
  if [ -e "/$p" ]; then pfade+=("$p"); fi
done

set +e
nice -n 19 ionice -c3 tar -cf - -C / \
  --exclude='home/*/.cache' --exclude='home/*/.vscode-server' --exclude='home/*/.dotnet' \
  --exclude='mnt/pve/exchange/snippets/*.log*' \
  "${pfade[@]}" -C "$d" backup-info | nice -n 19 zstd -q -9
status=("${PIPESTATUS[@]}")
set -e
# tar 1 = eine Datei hat sich beim Lesen geändert, das ist in Ordnung
[ "${status[0]}" -le 1 ] && [ "${status[1]}" -eq 0 ]
