#!/usr/bin/env python3
"""Prüft die Logs in VictoriaLogs (dussel) und meldet Auffälligkeiten per Apprise an Telegram.

Läuft auf vmdocker alle 5 Minuten (homelab-log-alarm.timer, Rolle log_alarm).
Regeln: rules.json. Schalter:
  --trocken [--seit 48h]  nur anzeigen, was gemeldet würde; nichts senden, nichts merken
  --test                  eine als Test markierte Nachricht senden
"""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request
from datetime import datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

BASIS = Path(__file__).resolve().parent
ORTSZEIT = ZoneInfo("Europe/Berlin")
MAX_TEXT = 3500


def abfragen(regeln, query):
    daten = urllib.parse.urlencode({"query": query, "limit": 1000}).encode()
    with urllib.request.urlopen(regeln["victorialogs"] + "/select/logsql/query", daten, timeout=60) as antwort:
        return [json.loads(z) for z in antwort.read().decode().splitlines() if z.strip()]


def schwaerzen(text):
    text = re.sub(r"(?i)(token|passw(or)?d|passwd|secret|api_?key|authorization)([=: ]+)\S+", r"\1\3***", text)
    text = re.sub(r"/api/push/\w+", "/api/push/***", text)
    return re.sub(r"\b\d{6,}:[\w-]{30,}\b", "***", text)


def muster(text):
    """Gleiche Meldung mit anderen Zahlen ist dieselbe Meldung."""
    return re.sub(r"[0-9a-f]{8,}|\d+", "N", text.lower())[:200]


def kurz(*teile):
    return hashlib.sha256("\x00".join(teile).encode()).hexdigest()[:20]


def dauer(sekunden):
    minuten = int(sekunden // 60)
    return f"{minuten} min" if minuten < 120 else f"{minuten // 60} h"


def ruhezeit_rest(jetzt, fenster):
    """Sekunden seit Ende der Ruhezeit; 0 innerhalb, None ohne Ruhezeit."""
    if not fenster:
        return None
    ort = datetime.fromtimestamp(jetzt, ORTSZEIT)
    von, bis = (datetime.combine(ort.date(), datetime.strptime(t, "%H:%M").time(), ORTSZEIT) for t in fenster)
    if von <= ort < bis:
        return 0
    if ort < von:
        bis -= timedelta(days=1)
    return jetzt - bis.timestamp()


def verstummt(regeln, stand, jetzt):
    zeilen = abfragen(regeln, "_time:7d | stats by (hostname) max(_time) letzte")
    letzte = {z["hostname"]: datetime.fromisoformat(z["letzte"].replace("Z", "+00:00")).timestamp() for z in zeilen}
    meldungen = []
    still = stand.setdefault("still", {})
    for host, cfg in regeln["hosts"].items():
        alter = jetzt - letzte.get(host, jetzt - 7 * 86400)
        seit_ruhe = ruhezeit_rest(jetzt, cfg.get("ruhe"))
        if seit_ruhe == 0:
            continue
        wirksam = alter if seit_ruhe is None else min(alter, seit_ruhe)
        if wirksam > cfg["minuten"] * 60 and host not in still:
            still[host] = jetzt
            meldungen.append(f"🔇 {host}: seit {dauer(alter)} keine Logs")
        elif host in still and alter <= cfg["minuten"] * 60:
            del still[host]
            meldungen.append(f"✅ {host}: sendet wieder")
    for host in [h for h in still if h not in regeln["hosts"]]:
        del still[host]
    return meldungen


def treffer(regeln, stand, jetzt, seit):
    gesehen = stand.setdefault("gesehen", {})  # Zeile -> Zeitpunkt, damit jede nur einmal zählt
    gemeldet = stand.setdefault("gemeldet", {})  # Muster -> [zuletzt gemeldet, seither unterdrückt]
    meldungen = []
    for regel in regeln["regeln"]:
        gruppen = {}
        for z in abfragen(regeln, f"_time:{seit} ({regel['filter']}) | sort by (_time) desc"):
            zeile = kurz(regel["name"], z["_time"], z.get("hostname", ""), z.get("_msg", ""))
            if zeile in gesehen:
                continue
            gesehen[zeile] = jetzt
            text = " ".join(z.get("_msg", "").split())
            schluessel = kurz(regel["name"], z.get("hostname", "?"), muster(text))
            gruppe = gruppen.setdefault(schluessel, {"host": z.get("hostname", "?"), "text": text, "n": 0})
            gruppe["n"] += 1
        buendel = {}
        for schluessel, g in gruppen.items():
            zuletzt, unterdrueckt = gemeldet.get(schluessel, [0, 0])
            if jetzt - zuletzt < regeln["wiederholung_stunden"] * 3600:
                gemeldet[schluessel] = [zuletzt, unterdrueckt + g["n"]]
                continue
            gemeldet[schluessel] = [jetzt, 0]
            b = buendel.setdefault(g["host"], {"n": 0, "texte": []})
            b["n"] += g["n"] + unterdrueckt
            b["texte"].append(schwaerzen(g["text"])[:150])
        for host, b in buendel.items():
            arten = len(b["texte"])
            mehr = f" ({b['n']}×, {arten} Arten)" if arten > 1 else f" ({b['n']}×)" if b["n"] > 1 else ""
            zeilen = b["texte"][:5] + ([f"… und {arten - 5} weitere"] if arten > 5 else [])
            meldungen.append(f"{regel['titel']} auf {host}{mehr}:\n" + "\n".join(zeilen))
    for schluessel, wann in list(gesehen.items()):
        if jetzt - wann > 86400:
            del gesehen[schluessel]
    return meldungen


def apprise_adresse():
    ip = subprocess.run(
        ["docker", "inspect", "-f", "{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}", "apprise"],
        check=True, capture_output=True, text=True, timeout=30,
    ).stdout.split()[0]
    return f"http://{ip}:8000/notify"


def senden(text):
    if len(text) > MAX_TEXT:
        text = text[:MAX_TEXT] + "\n… gekürzt, alles in https://logs.webdesjan.de/select/vmui/"
    # Apprise wartet sonst nur 4 s auf Telegram: Die Nachricht kommt an, gilt aber als
    # gescheitert und wird beim nächsten Lauf noch einmal geschickt.
    ziel = f"tgram://{os.environ['TELEGRAM_TOKEN']}/{os.environ['TELEGRAM_CHAT_ID']}?cto=10&rto=30"
    anfrage = urllib.request.Request(
        apprise_adresse(),
        json.dumps({"urls": ziel, "title": "Homelab-Logs", "body": text}).encode(),
        {"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(anfrage, timeout=60) as antwort:  # Fehlerstatus wirft eine Ausnahme
        antwort.read()


def lebenszeichen():
    url = os.environ.get("KUMA_PUSH_URL")
    if url:
        urllib.request.urlopen(url + "?status=up&msg=OK", timeout=30).read()


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--trocken", action="store_true")
    p.add_argument("--test", action="store_true")
    p.add_argument("--seit", default="30m")
    args = p.parse_args()
    if args.test:
        senden("🧪 TEST: Die Log-Alarme sind eingerichtet. Kein Handlungsbedarf.")
        print("Testnachricht an Apprise übergeben")
        return 0

    regeln = json.loads((BASIS / "rules.json").read_text())
    datei = Path(os.environ.get("STATE_DIRECTORY", "/var/lib/homelab-log-alarm")) / "stand.json"
    stand = json.loads(datei.read_text()) if datei.exists() and not args.trocken else {}
    jetzt = time.time()
    abfrage_ok = True
    try:
        meldungen = verstummt(regeln, stand, jetzt) + treffer(regeln, stand, jetzt, args.seit)
        if stand.pop("fehler", 0) >= 2:
            meldungen.insert(0, "✅ VictoriaLogs ist wieder abfragbar")
    except (OSError, ValueError) as fehler:
        abfrage_ok = False
        print(f"VictoriaLogs nicht abfragbar: {fehler}", file=sys.stderr)
        stand = json.loads(datei.read_text()) if datei.exists() else {}
        stand["fehler"] = stand.get("fehler", 0) + 1
        # erst beim zweiten Mal, ein einzelner Aussetzer ist keine Meldung wert
        meldungen = ["⚠️ VictoriaLogs auf dussel ist nicht abfragbar, die Log-Alarme sind blind"] \
            if stand["fehler"] == 2 else []

    if args.trocken:
        print("\n\n".join(meldungen) or "nichts zu melden")
        return 0 if abfrage_ok else 1
    if meldungen:
        senden("\n\n".join(meldungen))  # scheitert das, bleibt der Stand alt und der nächste Lauf meldet erneut
        print(f"{len(meldungen)} Meldungen gesendet")
    gemeldet = stand.get("gemeldet", {})
    for schluessel, (zuletzt, _) in list(gemeldet.items()):
        if jetzt - zuletzt > 7 * 86400:
            del gemeldet[schluessel]
    neu = datei.with_suffix(".neu")
    neu.write_text(json.dumps(stand))
    neu.replace(datei)
    if abfrage_ok:
        lebenszeichen()
    return 0 if abfrage_ok else 1


if __name__ == "__main__":
    sys.exit(main())
