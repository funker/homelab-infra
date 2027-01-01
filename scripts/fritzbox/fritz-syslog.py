#!/usr/bin/env python3
"""Holt das Ereignisprotokoll der Fritzbox und schickt neue Einträge als Syslog an dussel.

FRITZ!OS kann selbst nicht an einen Syslog-Server senden. Liest nur
(DeviceInfo GetDeviceLog, Zugang wie fritz.py). Läuft auf primus alle 5 Minuten,
siehe homelab-fritzbox-log.timer.

  fritz-syslog.py          neue Einträge senden
  fritz-syslog.py --zeigen anzeigen statt senden, Merkstand bleibt
"""
import collections
import datetime
import json
import os
import socket
import sys
import urllib.request
import xml.etree.ElementTree as ET
import zoneinfo

import fritz

ZIEL = (os.environ.get("SYSLOG_ZIEL", "10.1.1.75"), 514)
MERKSTAND = os.path.join(
    os.environ.get("STATE_DIRECTORY") or os.path.expanduser("~/.local/state/homelab-fritzbox-log"),
    "gesendet.json",
)
BERLIN = zoneinfo.ZoneInfo("Europe/Berlin")


def protokoll():
    """Zeilen des Ereignisprotokolls, neueste zuerst."""
    typ, pfad = fritz.dienste()["DeviceInfo:1"]
    speicher = urllib.request.HTTPPasswordMgrWithDefaultRealm()
    speicher.add_password(None, fritz.URL, *fritz.zugang())
    oeffner = urllib.request.build_opener(urllib.request.HTTPDigestAuthHandler(speicher))
    anfrage = urllib.request.Request(fritz.URL + pfad, data=(
        '<?xml version="1.0"?>'
        '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
        's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
        f'<s:Body><u:GetDeviceLog xmlns:u="{typ}"></u:GetDeviceLog></s:Body></s:Envelope>'
    ).encode(), headers={
        "Content-Type": 'text/xml; charset="utf-8"',
        "SOAPAction": f'"{typ}#GetDeviceLog"',
    })
    with oeffner.open(anfrage, timeout=15) as antwort:
        baum = ET.parse(antwort)
    text = next(k for k in baum.iter() if k.tag == "NewDeviceLog").text or ""
    return [z.strip() for z in text.splitlines() if z.strip()]


def meldung(zeile):
    """'31.12.26 03:33:43 Text' als RFC-5424-Meldung mit dem Zeitpunkt der Box."""
    try:
        zeit = datetime.datetime.strptime(zeile[:17], "%d.%m.%y %H:%M:%S").replace(tzinfo=BERLIN)
        text = zeile[18:]
    except ValueError:
        zeit, text = datetime.datetime.now(BERLIN), zeile
    # <134> = local0.info
    return f"<134>1 {zeit.isoformat()} fritzbox FRITZBox - - - {text}"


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
    offen = neue(protokoll(), gesendet)
    if sys.argv[1:] == ["--zeigen"]:
        print("\n".join(meldung(z) for z in offen))
        return
    if not offen:
        return
    with socket.create_connection(ZIEL, timeout=10) as leitung:
        leitung.sendall("".join(meldung(z) + "\n" for z in offen).encode())
    # Erst nach dem Senden merken: ist dussel weg, kommt alles beim nächsten Lauf.
    os.makedirs(os.path.dirname(MERKSTAND), exist_ok=True)
    with open(MERKSTAND + ".neu", "w", encoding="utf-8") as datei:
        json.dump((gesendet + offen)[-2000:], datei, ensure_ascii=False)
    os.replace(MERKSTAND + ".neu", MERKSTAND)
    print(f"{len(offen)} Einträge gesendet")


if __name__ == "__main__":
    main()
