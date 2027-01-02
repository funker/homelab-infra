#!/usr/bin/env python3
"""Holt das Ereignisprotokoll der Fritzbox und schickt neue Einträge als Syslog an dussel.

FRITZ!OS kann selbst nicht an einen Syslog-Server senden. Liest die Seite
System > Ereignisse der Weboberfläche (data.lua), Zugang wie fritz.py. TR-064
GetDeviceLog liefert bei FRITZ!OS 7.57 nur die Internet-Ereignisse. Läuft auf
primus alle 5 Minuten, siehe homelab-fritzbox-log.timer.

  fritz-syslog.py          neue Einträge senden
  fritz-syslog.py --zeigen anzeigen statt senden, Merkstand bleibt
"""
import collections
import datetime
import hashlib
import json
import os
import socket
import sys
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
import zoneinfo

import fritz

ZIEL = (os.environ.get("SYSLOG_ZIEL", "10.1.1.75"), 514)
MERKSTAND = os.path.join(
    os.environ.get("STATE_DIRECTORY") or os.path.expanduser("~/.local/state/homelab-fritzbox-log"),
    "gesendet.json",
)
WEB = os.environ.get("FRITZ_WEB", "http://10.1.1.1")
BERLIN = zoneinfo.ZoneInfo("Europe/Berlin")


def web(pfad, daten=None):
    koerper = urllib.parse.urlencode(daten).encode() if daten else None
    with urllib.request.urlopen(WEB + pfad, koerper, timeout=15) as antwort:
        return antwort.read().decode()


def xml_feld(text, name):
    return ET.fromstring(text).findtext(name)


def sitzung():
    """Gültige Sitzungs-ID. Wiederverwendet, weil die Box jede Anmeldung protokolliert."""
    datei = os.path.join(os.path.dirname(MERKSTAND), "sid")
    try:
        with open(datei, encoding="utf-8") as f:
            sid = f.read().strip()
    except FileNotFoundError:
        sid = ""
    # Die Prüfung verlängert die Sitzung, sie verfällt sonst nach 20 Minuten Ruhe.
    if sid and xml_feld(web("/login_sid.lua?version=2&sid=" + sid), "SID") == sid:
        return sid

    benutzer, passwort = fritz.zugang()
    aufgabe = xml_feld(web("/login_sid.lua?version=2"), "Challenge")
    _, runden1, salz1, runden2, salz2 = aufgabe.split("$")
    schluessel = hashlib.pbkdf2_hmac("sha256", passwort.encode(), bytes.fromhex(salz1), int(runden1))
    schluessel = hashlib.pbkdf2_hmac("sha256", schluessel, bytes.fromhex(salz2), int(runden2))
    sid = xml_feld(web("/login_sid.lua?version=2", {
        "username": benutzer, "response": f"{salz2}${schluessel.hex()}",
    }), "SID")
    if not sid or not sid.strip("0"):
        sys.exit("Anmeldung an der Fritzbox fehlgeschlagen")
    os.makedirs(os.path.dirname(datei), exist_ok=True)
    with open(os.open(datei, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
        f.write(sid)
    return sid


def protokoll():
    """Ereignisse als (Gruppe, 'Datum Zeit Text'), neueste zuerst."""
    # filter=all immer mitschicken: die Box merkt sich sonst die letzte Auswahl.
    antwort = json.loads(web("/data.lua", {
        "xhr": "1", "sid": sitzung(), "page": "log", "lang": "de", "filter": "all",
    }))
    return [
        (e.get("group") or "-", f"{e['date']} {e['time']} {' '.join(e['msg'].split())}")
        for e in antwort["data"]["log"]
    ]


def meldung(zeile, gruppe="-"):
    """'31.12.26 03:33:43 Text' als RFC-5424-Meldung mit dem Zeitpunkt der Box."""
    try:
        zeit = datetime.datetime.strptime(zeile[:17], "%d.%m.%y %H:%M:%S").replace(tzinfo=BERLIN)
        text = zeile[18:]
    except ValueError:
        zeit, text = datetime.datetime.now(BERLIN), zeile
    # <134> = local0.info
    return f"<134>1 {zeit.isoformat()} fritzbox FRITZBox - {gruppe} - {text}"


def neue(zeilen, gesendet):
    """Noch nicht gesendete Zeilen, älteste zuerst. Gleiche Zeilen zählen einzeln."""
    rest = collections.Counter(gesendet)
    ergebnis = []
    for zeile in reversed(zeilen):
        if rest[zeile]:
            rest[zeile] -= 1
        else:
            ergebnis.append(zeile)
    return ergebnis


def main():
    try:
        with open(MERKSTAND, encoding="utf-8") as datei:
            gesendet = json.load(datei)
    except FileNotFoundError:
        gesendet = []
    eintraege = protokoll()
    gruppen = {zeile: gruppe for gruppe, zeile in eintraege}
    offen = neue([zeile for _, zeile in eintraege], gesendet)
    if sys.argv[1:] == ["--zeigen"]:
        print("\n".join(meldung(z, gruppen[z]) for z in offen))
        return
    if not offen:
        return
    with socket.create_connection(ZIEL, timeout=10) as leitung:
        leitung.sendall("".join(meldung(z, gruppen[z]) + "\n" for z in offen).encode())
    # Erst nach dem Senden merken: ist dussel weg, kommt alles beim nächsten Lauf.
    os.makedirs(os.path.dirname(MERKSTAND), exist_ok=True)
    with open(MERKSTAND + ".neu", "w", encoding="utf-8") as datei:
        json.dump((gesendet + offen)[-2000:], datei, ensure_ascii=False)
    os.replace(MERKSTAND + ".neu", MERKSTAND)
    print(f"{len(offen)} Einträge gesendet")


if __name__ == "__main__":
    main()
