---
name: doku-schreiben
description: Änderungen am Homelab im Repo funker/docs festhalten. Nutzen nach jeder Änderung an einem System und wenn Jan nach Doku fragt.
---
# Doku schreiben

Ziele: Jan soll später verstehen, was wo warum eingestellt ist. Seine Frau oder ein Freund soll im Notfall mit `notfall/` zurechtkommen.

1. **Zuerst `git pull`.** Mehrere Personen und KIs schreiben in dieses Repo.
2. **Richtige Stelle:** `systeme/` je System, `iac/` für Ansible und OpenTofu, `anleitungen/` für Schrittfolgen, `todo/cleanup.md` für Offenes. `generiert/` nie von Hand ändern.
3. **Protokoll:** Eintrag am Ende von `protokoll/JJJJ-MM.md` mit Datum, Problem oder Anlass, Gemacht, Rollback, Offen.
4. **Form:** Deutsch, Dateinamen in kebab-case, relative Markdown-Links, kein Frontmatter.
5. **Nie Passwörter, Tokens oder private Schlüssel.** Nur auf den LastPass-Eintrag verweisen.
6. Nur Geprüftes als Tatsache schreiben, sonst „laut Jan“ oder „ungeprüft“ dazu.
7. `notfall/` in einfacher Sprache, ohne Fachbegriffe.
