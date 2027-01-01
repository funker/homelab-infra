# Prüfskripte für Uptime Kuma (laufen auf tick)

| Skript | Takt | Push nur, wenn |
|---|---|---|
| `backup-check.py` | stündlich | jeder Gast des Backup-Jobs auf `nas1` in den letzten 36 h gesichert wurde |
| `dns-check.sh` | jede Minute | der Pi-hole einen Namen auflöst |
| `gundel-check.sh` | jede Minute | Traefik auf gundel antwortet (Ping und `tick` über 443) |
| `dussel-check.sh` | jede Minute | VictoriaLogs auf dussel antwortet und Port 514 offen ist |
| `franz-check.sh` | jede Minute | VERT auf franz antwortet (mit COEP-Kopfzeile) |

Bleibt der Push aus, alarmiert der Push-Monitor in Uptime Kuma per Telegram.
Ein neuer Gast im Job fehlt, bis er das erste Mal gesichert wurde.

## Einrichten (auf tick, als root)

```bash
install -D -m 755 -t /usr/local/lib/homelab-monitoring backup-check.py dns-check.sh gundel-check.sh dussel-check.sh franz-check.sh
install -m 644 -t /etc/systemd/system homelab-*-check.service homelab-*-check.timer
install -d -m 700 /etc/homelab-monitoring
# backup.url, dns.url, gundel.url, dussel.url und franz.url (chmod 600): Push-URL des Monitors ohne "?..." - nie ins Repo
systemctl daemon-reload
systemctl enable --now homelab-backup-check.timer homelab-dns-check.timer homelab-gundel-check.timer homelab-dussel-check.timer homelab-franz-check.timer
```

Ansehen: `journalctl -u homelab-backup-check -u homelab-dns-check`.
Ohne Push prüfen: `/usr/local/lib/homelab-monitoring/backup-check.py --kein-push`.

## Entfernen

```bash
systemctl disable --now homelab-backup-check.timer homelab-dns-check.timer homelab-gundel-check.timer homelab-dussel-check.timer homelab-franz-check.timer
rm -r /etc/systemd/system/homelab-*-check.* /usr/local/lib/homelab-monitoring /etc/homelab-monitoring
systemctl daemon-reload
```
