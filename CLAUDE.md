# Regeln für dieses Repo

Infrastruktur als Code fürs Homelab: OpenTofu, Ansible, Packer. Aufbau und Befehle stehen in [README.md](README.md).

## Zu Beginn

1. Das Doku-Repo `funker/docs` muss neben diesem Repo liegen (`../docs`). Dort `git pull`, dann `../docs/CLAUDE.md` lesen. Diese Regeln gelten auch hier.
2. Danach die Seiten in `../docs/iac/` und `../docs/systeme/`, um die es geht.

## Nachsehen: zuerst die Lese-Zugänge

Proxmox-Cluster (tick, trick, QDevice track), Docker-Dienste samt Traefik auf vmdocker, DNS mit Pi-hole (Technitium im Aufbau). Alle Maschinen: `ansible/inventory/hosts.yml`.

| System | Nur lesen über |
|---|---|
| Proxmox | MCP-Server `proxmox` (Token `mcp@pve!readonly`) |
| Docker | `curl http://127.0.0.1:2375/containers/json` (Dienst `docker-tunnel`) |
| Traefik | `ssh vmdocker 'docker exec traefik wget -qO- "http://127.0.0.1:8080/api/http/routers?per_page=500"'` (geht über SSH, also mit vollen Rechten: nur so abfragen) |
| Technitium | `source ~/.homelab.env`, API mit Parameter `token=`; je Server `$TECHNITIUM_THOMAS_URL`/`_TOKEN` und `$TECHNITIUM_LUDWIG_URL`/`_TOKEN` |
| Home Assistant | Connector (kann auch schreiben) |

SSH (`ssh tick`, `ssh vmdocker` …) hat volle Rechte. Damit nur ändern, was beauftragt ist. Einrichtung: [scripts/mgmt-lxc/lesezugang](scripts/mgmt-lxc/lesezugang/README.md).

## Regeln

- **Eine Änderung ist erst fertig, wenn sie im Protokoll in `funker/docs` steht.** Der Eintrag nennt den Commit aus diesem Repo.
- **Das Inventar `ansible/inventory/hosts.yml` enthält alle bekannten Maschinen und bleibt immer aktuell** (Jan, 24.12.2026). Neue, gelöschte, umgezogene oder neu entdeckte Maschinen im selben Zug eintragen, auch wenn sonst nichts an diesem Repo geändert wird.
- **PatchMon folgt dem Inventar** (Jan, 25.12.2026): neue Maschinen bekommen den Agent, gelöschte werden auch in PatchMon gelöscht. Ausnahme: `gilbert` (pfSense) bekommt keinen Agent (Jan, 26.12.2026). Einzelheiten: `../docs/systeme/patchmon.md`.
- Erst ansehen, dann ändern: `make plan` und `make check` ändern nichts. `make apply` und `make site` nur mit Jans Ja.
- Danach die Wirkung am Gerät prüfen, nicht nur die Erfolgsmeldung.
- Commit-Nachrichten sagen, was und warum.
- Zugangsdaten nur verschlüsselt mit SOPS. Nie im Klartext, auch nicht im Protokoll.
- Was hier als Code steht, nicht von Hand am Gerät ändern. Ist es doch passiert, die Änderung hierher übernehmen.
- Änderungen hier kommen per Pull Request nach `main`. Jan gibt sie frei.
