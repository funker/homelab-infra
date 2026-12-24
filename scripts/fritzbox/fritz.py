#!/usr/bin/env python3
"""Liest die Fritzbox per TR-064. Ruft nur Get-Aktionen auf, ändert nichts.

Zugang: ~/.config/fritzbox.env (Rechte 600) mit FRITZ_USER und FRITZ_PASSWORD.

  fritz.py                                  Überblick
  fritz.py dienste                          alle TR-064-Dienste
  fritz.py DIENST AKTION [Name=Wert ...]    z. B. DeviceInfo:1 GetInfo
"""
import os
import re
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

URL = os.environ.get("FRITZ_URL", "http://10.1.1.1:49000")
ENV = os.path.expanduser("~/.config/fritzbox.env")
GEHEIM = re.compile(r"password|passphrase|presharedkey|wepkey|securitykey", re.I)
UEBERBLICK = [
    ("DeviceInfo:1", "GetInfo"),
    ("Layer3Forwarding:1", "GetDefaultConnectionService"),
    ("WANIPConnection:1", "GetInfo"),
    ("WANIPConnection:1", "GetPortMappingNumberOfEntries"),
    ("LANHostConfigManagement:1", "GetInfo"),
    ("Hosts:1", "GetHostNumberOfEntries"),
]


def zugang():
    werte = {}
    with open(ENV, encoding="utf-8") as datei:
        for zeile in datei:
            name, gleich, wert = zeile.rstrip("\n").partition("=")
            if gleich:
                werte[name] = wert
    return werte["FRITZ_USER"], werte["FRITZ_PASSWORD"]


def dienste():
    """Kurzname -> (serviceType, controlURL) aus tr64desc.xml."""
    with urllib.request.urlopen(URL + "/tr64desc.xml", timeout=10) as antwort:
        baum = ET.parse(antwort)
    gefunden = {}
    for knoten in baum.iter():
        if knoten.tag.rsplit("}", 1)[-1] != "service":
            continue
        felder = {k.tag.rsplit("}", 1)[-1]: k.text for k in knoten}
        kurz = ":".join(felder["serviceType"].split(":")[-2:])
        gefunden[kurz] = (felder["serviceType"], felder["controlURL"])
    return gefunden


def aufruf(oeffner, dienst, aktion, argumente):
    if not re.fullmatch(r"(X_AVM-DE_)?Get[A-Za-z0-9_-]*", aktion) or "ConfigFile" in aktion:
        sys.exit(f"Nur lesende Get-Aktionen sind erlaubt, nicht: {aktion}")
    typ, pfad = dienst
    inhalt = "".join(f"<{n}>{escape(w)}</{n}>" for n, w in argumente)
    daten = (
        '<?xml version="1.0"?>'
        '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
        's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
        f'<s:Body><u:{aktion} xmlns:u="{typ}">{inhalt}</u:{aktion}></s:Body></s:Envelope>'
    ).encode()
    anfrage = urllib.request.Request(URL + pfad, data=daten, headers={
        "Content-Type": 'text/xml; charset="utf-8"',
        "SOAPAction": f'"{typ}#{aktion}"',
    })
    with oeffner.open(anfrage, timeout=15) as antwort:
        baum = ET.parse(antwort)
    ergebnis = next(k for k in baum.iter() if k.tag.endswith(f"}}{aktion}Response"))
    for feld in ergebnis:
        wert = "(verborgen)" if GEHEIM.search(feld.tag) and feld.text else feld.text or ""
        print(f"  {feld.tag.removeprefix('New')}: {wert}")


def main(args):
    alle = dienste()
    if args == ["dienste"]:
        print("\n".join(sorted(alle)))
        return
    if args and len(args) < 2:
        sys.exit(__doc__)
    benutzer, passwort = zugang()
    speicher = urllib.request.HTTPPasswordMgrWithDefaultRealm()
    speicher.add_password(None, URL, benutzer, passwort)
    oeffner = urllib.request.build_opener(urllib.request.HTTPDigestAuthHandler(speicher))
    if args:
        liste = [(args[0], args[1])]
        argumente = [a.split("=", 1) for a in args[2:]]
    else:
        liste, argumente = UEBERBLICK, []
    fehler = 0
    for kurz, aktion in liste:
        print(f"{kurz} {aktion}")
        if kurz not in alle:
            print("  Dienst gibt es auf dieser Box nicht")
            fehler += 1
            continue
        try:
            aufruf(oeffner, alle[kurz], aktion, argumente)
        except urllib.error.HTTPError as e:
            print(f"  Fehler HTTP {e.code} {e.reason}")
            fehler += 1
    sys.exit(1 if fehler else 0)


if __name__ == "__main__":
    main(sys.argv[1:])
