---
name: homelab-check
description: Zustand des Homelabs prüfen, ohne etwas zu ändern (Cluster, Platten, Backups, Container, Updates). Nutzen bei "Läuft alles?" oder vor größeren Änderungen.
---
# Homelab-Check (nur lesen)

| Bereich | Befehl |
|---|---|
| Cluster, Quorum | `ssh tick pvecm status` |
| Gäste | `ssh tick pvesh get /cluster/resources --type vm` |
| HA | `ssh tick ha-manager status` |
| Speicher | `pvesm status`, `zpool status -x` auf tick und trick |
| RAM | `free -m` auf tick und trick |
| Letzte Backups | `ssh tick pvesh get /cluster/tasks`, Einträge vom Typ `vzdump` |
| Docker | `docker --context vmdocker ps -a`, auf `unhealthy`, `Restarting`, `Exited` achten |
| Platte vmdocker | `ssh vmdocker df -h /` |
| Updates | `apt list --upgradable` je Host |

Kein Fehler, sondern gewollt:
- am-nas-1 ist nachts von 2 bis 7 Uhr aus. `synology-*` ist dann nicht erreichbar.
- am-nas-4 läuft nur sonntags ein paar Stunden.
- Gestoppte Gäste laut `systeme/proxmox.md` im Repo funker/docs.

Ergebnis: zuerst, was Jan tun muss, dann Auffälliges, dann „Rest in Ordnung“. Nichts reparieren, ohne vorher zu fragen.
