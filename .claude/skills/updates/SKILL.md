---
name: updates
description: Updates im Homelab sicher einspielen (Plan, Wartungsfenster, Sicherung, Update, Prüfen, Protokoll). Nutzen, wenn Jan etwas aktualisieren oder neu starten will.
---
# Updates einspielen

1. **Stand ansehen**, ohne zu ändern: PatchMon, WUD oder `apt list --upgradable`. Die Systemseite in funker/docs lesen, vor allem „Stolperfallen“. Für die Proxmox-Nodes gilt der „Update-Plan“ in `systeme/proxmox.md`, für vmdocker `UPGRADE-PLAN.md` in `~/docker`.
2. **Plan zeigen und auf Jans Ja warten:** was, von welcher auf welche Version, was dabei ausfällt, Rückweg. authentik nie nebenbei aktualisieren (`systeme/authentik.md`).
3. **Sicherung mit Rückweg:** letztes Backup prüfen. Bei LXC und VM zusätzlich ein Snapshot. Container auf vmdocker: `~/upgrade/update-one.sh`.
4. **Wartungsfenster in Uptime Kuma** für alles Überwachte, das neu startet oder die Verbindung verliert, auch für Abhängiges (vmdocker reißt Traefik und authentik mit). Vor dem Neustart anlegen (Jan).
5. **Aktualisieren.** community-scripts-Container: `update` im Container, dabei die Ausnahmen in `systeme/proxmox.md` beachten.
6. **Wirkung prüfen:** Der Dienst tut wieder, was er soll, nicht nur die Erfolgsmeldung. Danach Skill `homelab-check`, wenn ein Node oder vmdocker betroffen war.
7. **Wartungsfenster wieder entfernen** (Jan), auch wenn das Update gescheitert ist und der Alarm dann berechtigt ist. Dauerhafte Fenster für Ruhezeiten bleiben.
8. **Protokoll** mit dem Skill `doku-schreiben`. Offenes nach `todo/cleanup.md`. Alte Snapshots löschen, wenn alles läuft.

**Uptime Kuma ändern:** Stehen die Werkzeuge des MCP `uptime-kuma` zur Verfügung, diese nehmen. Sonst per SSH auf oracleolaf in der Datenbank (`systeme/monitoring.md`), vorher Dump, danach den Container neu starten.
