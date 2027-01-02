#!/usr/bin/env python3
"""Liest das Log eines UniFi-APs per SSH mit und schickt es als Syslog an dussel.

Ohne UniFi-Gateway verteilt der Controller die Syslog-Einstellung nicht an die
APs. Läuft auf primus, je AP eine Instanz von homelab-ap-log@.service. Auf dem AP
wird nur gelesen (logread).

  ap-log.py ap1|ap2|ap3
"""
import collections
import datetime
import json
import os
import re
import signal
import socket
import subprocess
import sys
import zoneinfo

APS = {"ap1": "10.1.1.125", "ap2": "10.1.1.232", "ap3": "10.1.1.233"}
ZIEL = (os.environ.get("SYSLOG_ZIEL", "10.1.1.75"), 514)
ORDNER = os.path.expanduser("~/.local/state/homelab-ap-log")
BERLIN = zoneinfo.ZoneInfo("Europe/Berlin")
MERKEN = 5000  # mehr als in den Logpuffer eines APs passt
# Reißt die Verbindung ab, endet stdin. Ohne das bliebe logread auf dem AP liegen.
FERN = ("exec 3<&0; logread -l 2000 -f & p=$!; "
        "(cat <&3; kill $p) >/dev/null 2>&1 & wait $p")

FACILITY = {name: nr for nr, name in enumerate(
    "kern user mail daemon auth syslog lpr news uucp cron authpriv ftp".split())}
FACILITY.update({f"local{i}": 16 + i for i in range(8)})
SEVERITY = {name: nr for nr, name in enumerate(
    "emerg alert crit err warn notice info debug".split())}
# 'Sat Jan  2 01:44:37 2027 authpriv.info dropbear[10243]: Text'
ZEILE = re.compile(
    r"(\w{3} \w{3} [ \d]\d \d\d:\d\d:\d\d \d{4}) (\w+)\.(\w+) (?:([^\s:\[]+)(?:\[(\d+)\])?: )?(.*)")


def meldung(zeile, ap):
    """Zeile von logread als RFC-5424-Meldung."""
    treffer = ZEILE.fullmatch(zeile)
    if not treffer:
        return f"<14>1 {datetime.datetime.now(BERLIN).isoformat()} {ap} logread - - - {zeile}"
    zeit, facility, severity, programm, pid, text = treffer.groups()
    zeit = datetime.datetime.strptime(zeit, "%a %b %d %H:%M:%S %Y").replace(tzinfo=BERLIN)
    pri = FACILITY.get(facility, 1) * 8 + SEVERITY.get(severity, 6)
    return f"<{pri}>1 {zeit.isoformat()} {ap} {programm or '-'} {pid or '-'} - - {text}"


def main():
    ap = sys.argv[1]
    os.makedirs(ORDNER, exist_ok=True)
    merkstand = os.path.join(ORDNER, f"{ap}.json")
    try:
        with open(merkstand, encoding="utf-8") as datei:
            gesendet = collections.deque(json.load(datei), MERKEN)
    except FileNotFoundError:
        gesendet = collections.deque(maxlen=MERKEN)
    # Beim Verbinden liefert der AP seinen ganzen Puffer: schon Gesendetes überspringen.
    bekannt = collections.Counter(gesendet)

    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    ssh = subprocess.Popen([
        "ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10",
        "-o", "ServerAliveInterval=15", "-o", "ServerAliveCountMax=4",
        "-o", "StrictHostKeyChecking=accept-new",
        "-o", f"UserKnownHostsFile={ORDNER}/known_hosts",
        "-i", os.path.expanduser("~/.ssh/id_ed25519"),
        f"primus@{APS[ap]}", FERN,
    ], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    try:
        with socket.create_connection(ZIEL, timeout=10) as leitung:
            rest = b""
            while stueck := os.read(ssh.stdout.fileno(), 65536):
                *zeilen, rest = (rest + stueck).split(b"\n")
                neu = []
                for zeile in (z.decode(errors="replace") for z in zeilen):
                    if bekannt[zeile]:
                        bekannt[zeile] -= 1
                    else:
                        neu.append(zeile)
                if not neu:
                    continue
                leitung.sendall("".join(meldung(z, ap) + "\n" for z in neu).encode())
                # Erst nach dem Senden merken: ist dussel weg, kommt es noch einmal.
                gesendet.extend(neu)
                with open(merkstand + ".neu", "w", encoding="utf-8") as datei:
                    json.dump(list(gesendet), datei)
                os.replace(merkstand + ".neu", merkstand)
    finally:
        ssh.terminate()
    sys.exit(f"Verbindung zu {ap} beendet")


if __name__ == "__main__":
    main()
