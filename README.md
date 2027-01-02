# homelab-infra

Infrastruktur als Code für das Homelab: **OpenTofu** legt Maschinen und
DNS-Einträge an, **Ansible** konfiguriert die Systeme. Die ausführliche
Dokumentation (inkl. Notfall-Anleitung) liegt im Repo
[funker/docs](https://github.com/funker/docs/tree/main/iac).

## Aufbau

| Ordner | Inhalt |
|---|---|
| `tofu/proxmox` | VMs und LXCs im Cluster (Provider bpg/proxmox) |
| `tofu/cloudflare` | DNS-Zone webdesjan.de |
| `tofu/backend.hcl` | gemeinsamer State-Speicher (Cloudflare R2, verschlüsselt) |
| `ansible/` | Inventar, Playbooks, Rollen (`common`, `docker_host`, `dotfiles`, `track_backup`, `notfall_druck`) |
| `compose/` | Compose-Dateien für Hosts ohne eigenes Repo (`am-nas-1`, `baptist`) |
| `packer/` | Debian-13-Template für Proxmox |
| `secrets/` | mit SOPS/age verschlüsselte Zugangsdaten (`*.sops.env`) |
| `scripts/` | Einrichtung des Steuerrechners und der Lese-Zugänge, Cloudflare-Import, Fritzbox lesen per TR-064 (`fritzbox/fritz.py`), ihr Ereignisprotokoll an den Syslog-Server (`fritzbox/fritz-syslog.py`), die Logs der UniFi-APs an den Syslog-Server (`unifi-ap-log/ap-log.py`), Erinnerung ans Protokoll |
| `CLAUDE.md` | Regeln für KI-Assistenten, verweist auf die Regeln in `funker/docs` |
| `_migrate/` | alte Ansible-Vault-Datei, wird nach SOPS übernommen und dann gelöscht |

## Schnellstart (WSL auf WS-Jan)

```bash
git clone git@github.com:funker/homelab-infra.git && cd homelab-infra
./scripts/setup-steuerrechner.sh     # Werkzeuge, age-Schlüssel, Ansible-Key
make help
```

## Inventar

[`ansible/inventory/hosts.yml`](ansible/inventory/hosts.yml) listet alle bekannten
Maschinen, auch solche, die Ansible nicht verwaltet. `make ping` und `make site`
sprechen nur die Verwaltungsgruppen an.

## Updates

Kalender und Ablauf: [funker/docs, Updates](https://github.com/funker/docs/blob/main/anleitungen/updates.md).
Wellen stehen im Inventar (`update_a`, `update_b`, `update_c`).

| Playbook | Macht |
|---|---|
| `update.yml` | apt je Gast mit Snapshot, Neustart, Prüfung (`make update-plan`, `make update`) |
| `update-nodes.yml` | Pakete auf Nodes, track, pbs1, ohne Neustart |
| `update-aufraeumen.yml` | Update-Snapshots eines Tages löschen |
| `docker-check.yml` | nicht laufende oder ungesunde Container (`make docker-check`) |
| `docker-update.yml` | Container neu ziehen und prüfen |

## Zweiter Traefik (gundel)

`ansible/playbooks/traefik-fallback.yml` (nicht Teil von `site.yml`) richtet auf
gundel (10.1.1.33) einen zweiten Traefik für die Ziele ein, die nicht auf
vmdocker liegen. Router-Dateien und Cloudflare-Token liest der Lauf von
vmdocker. Nach Änderungen an diesen Router-Dateien erneut ausführen.

Der CrowdSec-Bouncer auf gundel fragt die LAPI auf vmdocker (10.1.1.102:8087).
Die Firewall-Regel davor setzt `ansible/playbooks/crowdsec-lapi.yml`: nur
gundel kommt durch.

Das Traefik-Accesslog auf gundel wertet ein CrowdSec-Agent aus (Rolle
`crowdsec_agent`, Teil von `traefik-fallback.yml`) und meldet an dieselbe LAPI.

`ansible/playbooks/traefik-vip.yml` richtet mit keepalived die gemeinsame
Adresse 10.1.1.200 ein: normal auf vmdocker, bei Ausfall von Traefik dort auf
gundel.

## Sicherung von track

`ansible/playbooks/backup-track.yml` (nicht Teil von `site.yml`) richtet auf
primus einen Timer ein, der täglich die Konfiguration von track holt. Anleitung:
[track wiederherstellen](https://github.com/funker/docs/blob/main/anleitungen/track-wiederherstellen.md).

## Ausdruck des Notfall-Handbuchs (pausiert)

`ansible/playbooks/notfall-druck.yml` (nicht Teil von `site.yml`) richtet auf
primus einen Timer ein, der am 1. jedes Monats das
[Notfall-Handbuch](https://github.com/funker/docs/blob/main/notfall/notfall-handbuch.pdf)
auf dem Brother druckt, wenn sich sein Inhalt seit dem letzten Ausdruck geändert
hat. `notfall_druck_aktiv` steht auf `false` (Jan, 02.01.2027: erst nach den
großen Umbauten). Noch nicht ausgerollt und nicht am Drucker getestet.

Grundregel: erst `make plan` bzw. `make check` (ändert nichts), dann
`make apply` bzw. `make site`.
