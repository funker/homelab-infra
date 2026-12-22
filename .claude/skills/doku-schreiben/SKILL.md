---
name: doku-schreiben
description: Änderungen am Homelab im Repo funker/docs festhalten. Nutzen nach jeder Änderung an einem System und wenn Jan nach Doku fragt.
---
# Doku schreiben

Alle Regeln stehen in `CLAUDE.md` im Repo `funker/docs` und nur dort. So laufen sie nicht auseinander.

1. In `funker/docs` `git pull`, dann `CLAUDE.md` lesen.
2. Protokolleintrag nach `vorlagen/protokoll.md` schreiben, mit dem Commit aus dem geänderten Repo.
3. Betroffene Seiten in `systeme/` anpassen, `last_updated` setzen, bei Bedarf „Stolperfallen“ ergänzen. Ist der Notfall betroffen, auch `notfall/`.
4. `python3 scripts/doku-check.py` laufen lassen, bis nichts mehr gemeldet wird.
5. Alles in einem Commit. Reine Doku-Änderungen darf Claude selbst nach `main` übernehmen (Jan, 22.12.2026).
