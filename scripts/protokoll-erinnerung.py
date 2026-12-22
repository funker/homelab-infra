#!/usr/bin/env python3
"""Stop-Hook für Claude Code: Infrastruktur geändert, aber kein Protokolleintrag?

Vergleicht dieses Repo mit origin/main und sucht im Doku-Repo daneben
(../docs, sonst DOCS_DIR) nach einem neuen Protokolleintrag. Exit 2 gibt den
Hinweis einmal an Claude zurück. Ändert nichts.

Grenze: Der Eintrag wird nur erkannt, solange er in ../docs noch nicht auf
main ist oder dort seit dem Abzweig dieses Branches dazukam.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = Path(os.environ.get("DOCS_DIR") or ROOT.parent / "docs")
INFRA = ("tofu/", "ansible/", "packer/", "secrets/", "scripts/")


def git(repo: Path, *args: str) -> list[str] | None:
    if not repo.is_dir():
        return None
    r = subprocess.run(
        ["git", "-c", "core.quotepath=off", *args],
        cwd=repo, capture_output=True, text=True, encoding="utf-8",
    )
    return r.stdout.splitlines() if r.returncode == 0 else None


def geaendert(repo: Path) -> set[str] | None:
    status = git(repo, "status", "--porcelain", "--untracked-files=all")
    commits = git(repo, "diff", "--name-only", "origin/main...HEAD")
    if status is None or commits is None:
        return None
    return {z[3:].split(" -> ")[-1].strip('"') for z in status} | set(commits)


def pruefe() -> str | None:
    hier = geaendert(ROOT)
    if hier is None:
        return "origin/main fehlt in homelab-infra, die Prüfung prüft gerade nichts."
    infra = sorted(f for f in hier if f.startswith(INFRA))
    if not infra:
        return None
    doku = geaendert(DOCS)
    if doku is None:
        return f"Infrastruktur geändert, aber {DOCS} ist kein nutzbarer Klon von funker/docs. Protokolleintrag bitte dort von Hand sicherstellen."
    if any(f.startswith("protokoll/") for f in doku):
        return None
    # Schon nach main übernommen? Dann gibt es dort einen Eintrag seit dem Abzweig.
    basis = git(ROOT, "log", "-1", "--format=%cI", "origin/main")
    if basis and git(DOCS, "log", "origin/main", f"--since={basis[0]}", "--format=%h", "--", "protokoll/"):
        return None
    return "Infrastruktur geändert, aber kein Protokolleintrag in funker/docs: " + ", ".join(infra[:10])


def main() -> int:
    sys.stderr.reconfigure(encoding="utf-8")
    try:
        eingabe = json.load(sys.stdin)
    except ValueError:
        eingabe = {}
    hinweis = pruefe()
    if not hinweis:
        return 0
    print("PROTOKOLL: " + hinweis, file=sys.stderr)
    # Nur einmal nachhaken, sonst käme die Sitzung nie zum Ende.
    return 0 if eingabe.get("stop_hook_active") else 2


if __name__ == "__main__":
    sys.exit(main())
