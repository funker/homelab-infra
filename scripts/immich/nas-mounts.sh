#!/usr/bin/env bash
# Bindet die Fotos von am-nas-1 auf dem Node ein, auf dem dorette (CT 10020) läuft,
# und reicht /mnt/nas1 in den Container durch. Als root auf dem Node, mehrfach ausführbar.
# Die NFS-Regeln auf der NAS (Freigaben photo nur lesend, immich) gelten nur für tick.
set -euo pipefail

NAS=10.1.1.241
CTID=10020

for dir in photo immich; do
  mkdir -p "/mnt/nas1/$dir"
  # Leerer Einhängepunkt ist unveränderbar: ohne NAS kann nichts lokal landen.
  mountpoint -q "/mnt/nas1/$dir" || chattr +i "/mnt/nas1/$dir"
done

opts="_netdev,nofail,soft,timeo=600,retrans=2,x-systemd.mount-timeout=30"
grep -q ' /mnt/nas1/photo ' /etc/fstab ||
  echo "$NAS:/volume2/photo /mnt/nas1/photo nfs ro,$opts 0 0" >>/etc/fstab
grep -q ' /mnt/nas1/immich ' /etc/fstab ||
  echo "$NAS:/volume2/immich /mnt/nas1/immich nfs rw,$opts 0 0" >>/etc/fstab

# War die NAS beim Start aus, holt der Timer das Einhängen nach.
cat >/etc/systemd/system/nas1-mounts.service <<'UNIT'
[Unit]
Description=Fehlende NFS-Mounts von am-nas-1 nachholen
[Service]
Type=oneshot
ExecStart=/bin/sh -c 'for d in photo immich; do mountpoint -q /mnt/nas1/$d || mount /mnt/nas1/$d || true; done'
UNIT
cat >/etc/systemd/system/nas1-mounts.timer <<'UNIT'
[Unit]
Description=NFS-Mounts von am-nas-1 alle 5 Minuten prüfen
[Timer]
OnBootSec=2min
OnUnitActiveSec=5min
[Install]
WantedBy=timers.target
UNIT
systemctl daemon-reload
systemctl enable --now nas1-mounts.timer
systemctl start nas1-mounts.service

# rslave: später eingehängte Freigaben erscheinen auch im laufenden Container.
conf="/etc/pve/lxc/$CTID.conf"
if [ -f "$conf" ] && ! grep -q '/mnt/nas1 mnt/nas1' "$conf"; then
  echo 'lxc.mount.entry: /mnt/nas1 mnt/nas1 none rbind,rslave,create=dir 0 0' >>"$conf"
  echo "Container $CTID einmal neu starten, damit /mnt/nas1 erscheint."
fi
findmnt -t nfs,nfs4 | grep nas1 || true
