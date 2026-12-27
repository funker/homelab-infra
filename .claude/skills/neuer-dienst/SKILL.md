---
name: neuer-dienst
description: Einen neuen Dienst mit Weboberfläche vollständig einbinden (Route, Anmeldung, DNS, Homepage, Uptime Kuma, Backup, PatchMon, Doku). Nutzen, wenn ein Dienst neu dazukommt, umzieht oder entfernt wird.
---
# Neuer Dienst

Die Regeln stehen in `CLAUDE.md` dieses Repos und im Repo funker/docs. Die Systemseiten (`systeme/…`) liegen dort.

**Zuerst planen und auf Jans Ja warten:** Wo läuft er (Container auf vmdocker oder eigener LXC, dann Skill `neuer-lxc`), unter welchem Namen, von wo erreichbar, wer darf hinein.

| Schritt | Wo | Nachlesen |
|---|---|---|
| Route | `~/docker/traefik/config/conf/*.yaml` auf vmdocker (File-Router) | `systeme/traefik.md` |
| Anmeldung | authentik, Forward-Auth oder OIDC, Zugriff nur für die Gruppe oder Person, die ihn braucht. Ein Proxy-Provider muss ins Embedded Outpost | `systeme/authentik.md` |
| DNS | Technitium `thomas`: A und PTR für neue Maschinen. `*.webdesjan.de` zeigt dort schon auf Traefik. Aktiv ist noch der Pi-hole, prüfen, was er für den Namen liefert | `systeme/netz.md`, „DNS-Einträge“ |
| Homepage | Kachel in `~/docker/homepage/config/services.yaml`, mit Widget, wenn es eines gibt. Zugangsdaten als `HOMEPAGE_VAR_*` in `~/docker/.env` | `systeme/vmdocker.md`, „Homepage“ |
| Monitoring | Monitor in Uptime Kuma mit Tags. Ist das Ziel zeitweise aus, Wartungsfenster dazu | `systeme/monitoring.md` |
| Backup | Neuen Gast in den Proxmox-Backup-Job aufnehmen. Daten außerhalb von Gästen eigens klären | `konzept/backup.md` |
| Neue Maschine | `ansible/inventory/hosts.yml`, PatchMon mit `scripts/patchmon/aufnehmen.sh <ssh-alias>` | `systeme/patchmon.md` |
| Doku | Skill `doku-schreiben` | |

Änderungen in `~/docker` mit `./pushupdates.sh "Grund"` sichern. Vorher `git status`: das Skript nimmt alles aus dem Ordner mit.

**Fertig erst, wenn geprüft:** Seite lädt, Anmeldung greift (und ohne Anmeldung kommt man nicht hinein), Kachel zeigt Werte, Monitor ist grün.

**Entfernen:** dieselbe Tabelle rückwärts, auch den Host in PatchMon löschen.
