#!/usr/bin/env python3
"""Meldet an Uptime Kuma, wenn jeder Gast des täglichen Backup-Jobs ein
erfolgreiches Backup hat, das jünger als 36 Stunden ist. Läuft auf tick,
liest nur (pvesh get). Fehlt eines, bleibt der Push aus und Kuma alarmiert.

Aufruf: backup-check.py [--kein-push]
"""
import json
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request

STORAGE = "nas1"
MAX_ALTER = 36 * 3600
URL_DATEI = "/etc/homelab-monitoring/backup.url"


def pvesh(pfad, *args):
    aus = subprocess.run(
        ["pvesh", "get", pfad, *args, "--output-format", "json"],
        check=True, capture_output=True, text=True, timeout=120,
    ).stdout
    return json.loads(aus)


def erwartete_gaeste():
    # Nur was im Job steht UND noch existiert: Gelöschte alarmieren nicht.
    gaeste = {
        int(g["vmid"]): g["name"]
        for g in pvesh("/cluster/resources", "--type", "vm")
        if not g.get("template")
    }
    erwartet = set()
    for job in pvesh("/cluster/backup"):
        if not job.get("enabled", 1) or job.get("storage") != STORAGE:
            continue
        if job.get("all"):
            ohne = {int(v) for v in str(job.get("exclude", "")).split(",") if v}
            erwartet |= set(gaeste) - ohne
        else:
            erwartet |= {int(v) for v in str(job.get("vmid", "")).split(",") if v}
    return {v: gaeste[v] for v in erwartet if v in gaeste}


def gesicherte_gaeste():
    seit = str(int(time.time()) - MAX_ALTER)
    fertig = set()
    for node in pvesh("/nodes"):
        if node.get("status") != "online":
            continue
        basis = f"/nodes/{node['node']}/tasks"
        aufgaben = pvesh(basis, "--typefilter", "vzdump", "--source", "all",
                         "--since", seit, "--limit", "500")
        for aufgabe in aufgaben:
            log = "\n".join(
                z.get("t", "")
                for z in pvesh(f"{basis}/{aufgabe['upid']}/log", "--limit", "100000")
            )
            if not re.search(rf"--storage {STORAGE}\b", log):
                continue
            # Steht erst nach Erfolg im Log; hängende Aufgaben liefern nichts.
            fertig |= {int(v) for v in re.findall(r"Finished Backup of (?:VM|CT) (\d+)", log)}
    return fertig


def main():
    erwartet = erwartete_gaeste()
    if not erwartet:
        sys.exit(f"Kein aktiver Backup-Job auf {STORAGE} gefunden")
    fehlt = sorted(set(erwartet) - gesicherte_gaeste())
    if fehlt:
        sys.exit("Ohne Backup seit 36 h: " + ", ".join(f"{v} {erwartet[v]}" for v in fehlt))
    meldung = f"{len(erwartet)} Gaeste gesichert"
    print(meldung)
    if "--kein-push" in sys.argv:
        return
    with open(URL_DATEI) as f:
        url = f.read().strip()
    abfrage = urllib.parse.urlencode({"status": "up", "msg": meldung})
    with urllib.request.urlopen(f"{url}?{abfrage}", timeout=30) as antwort:
        if not json.load(antwort).get("ok"):
            sys.exit("Uptime Kuma hat den Push abgelehnt")


if __name__ == "__main__":
    main()
