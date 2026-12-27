#!/usr/bin/python3
"""Ein Scan mit Ziel: paperless, duplex, jan oder steffi; gray oder color.

Aufruf von der Taste am Drucker (scan.sh) und vom MQTT-Dienst (remote.py).
"""
import datetime
import fcntl
import glob
import os
import shutil
import smtplib
import subprocess
import tempfile
import time
import urllib.request
from email.message import EmailMessage

MODES = {"gray": "True Gray", "color": "24bit Color[Fast]"}
RECIPIENTS = {"jan": os.environ.get("MAIL_JAN"), "steffi": os.environ.get("MAIL_STEFFI")}
TARGETS = ("paperless", "duplex", *RECIPIENTS)
ADF = "Automatic Document Feeder(left aligned)"
MAX_MAIL_BYTES = 18 * 1024 * 1024  # Gmail: 25 MB inklusive Kodierung


class ScanError(Exception):
    def __init__(self, state, text):
        super().__init__(text)
        self.state = state


def adf_loaded():
    url = f"http://{os.environ['SCANNER_IP']}/eSCL/ScannerStatus"
    try:
        with urllib.request.urlopen(url, timeout=5) as reply:
            return b"ScannerAdfLoaded" in reply.read()
    except OSError as err:
        raise ScanError("error", f"Drucker nicht erreichbar: {err}") from err


def find_device():
    out = subprocess.run(["scanimage", "-f", "%d%n"], capture_output=True, text=True, timeout=60).stdout
    for line in out.splitlines():
        if line.startswith("brother4:"):
            return line
    raise ScanError("error", "Scanner nicht gefunden")


def scan_pages(work, mode, glass_allowed, device):
    loaded = adf_loaded()
    if not loaded and not glass_allowed:
        raise ScanError("empty", "Einzug leer")
    source, batch = (ADF, []) if loaded else ("FlatBed", ["--batch-count=1"])
    # Direkt nach dem Tastendruck lässt sich das Gerät nicht immer öffnen.
    # scanimage endet bei leerem Einzug mit Fehlercode: es zählen die Seiten.
    for attempt in (1, 2, 3):
        time.sleep(2)
        subprocess.run(
            ["scanimage", "-d", device, "--source", source, "--mode", MODES[mode],
             "--resolution", "300", "-x", "210", "-y", "297", "--format=jpeg",
             f"--batch={work}/page-%04d.jpg", *batch],
            timeout=900,
        )
        pages = sorted(glob.glob(f"{work}/page-*.jpg"))
        if pages:
            return pages
        print(f"scan: Versuch {attempt} ohne Seite", flush=True)
    raise ScanError("error", "Keine Seite erhalten")


def deliver_file(pdf, folder, name):
    # Erst vollständig schreiben, dann umbenennen: Paperless sieht nur fertige PDFs
    os.makedirs(folder, exist_ok=True)
    tmp = os.path.join(folder, f".{name}.tmp")
    shutil.copyfile(pdf, tmp)
    os.rename(tmp, os.path.join(folder, name))


def deliver_mail(pdf, recipient, name):
    with open("/run/secrets/scanner-smtp-password", encoding="utf-8") as handle:
        password = handle.read().replace(" ", "").strip()
    if not password:
        raise ScanError("error", "Kein App-Passwort für den Mailversand hinterlegt")
    if os.path.getsize(pdf) > MAX_MAIL_BYTES:
        raise ScanError("error", "Scan ist für eine Mail zu groß")
    message = EmailMessage()
    message["From"] = os.environ["SMTP_USER"]
    message["To"] = recipient
    message["Subject"] = f"Scan {name}"
    message.set_content("Scan vom Drucker im Anhang.")
    with open(pdf, "rb") as handle:
        message.add_attachment(handle.read(), maintype="application", subtype="pdf", filename=name)
    with smtplib.SMTP("smtp.gmail.com", 587, timeout=60) as smtp:
        smtp.starttls()
        smtp.login(os.environ["SMTP_USER"], password)
        smtp.send_message(message)


def run(target, mode="gray", glass_allowed=False, device=None):
    """Gibt (Zustand, Text) zurück und wirft nicht."""
    if target not in TARGETS or mode not in MODES:
        return "error", f"Unbekannter Auftrag: {target}/{mode}"
    with open("/tmp/scan.lock", "w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return "busy", "Es läuft schon ein Scan"
        work = tempfile.mkdtemp(prefix="scan.", dir="/tmp")
        name = f"scan_{datetime.datetime.now():%Y-%m-%d_%H%M%S}.pdf"
        pdf = os.path.join(work, name)
        try:
            pages = scan_pages(work, mode, glass_allowed, device or find_device())
            subprocess.run(["img2pdf", *pages, "-o", pdf], check=True, timeout=300)
            if target == "paperless":
                deliver_file(pdf, "/consume", name)
            elif target == "duplex":
                deliver_file(pdf, "/consume/double-sided", name)
            else:
                # Mail-Ziele werden zugleich archiviert. Erst Paperless: Schlägt
                # der Versand fehl, ist das Dokument trotzdem abgelegt.
                deliver_file(pdf, "/consume", name)
                deliver_mail(pdf, RECIPIENTS[target], name)
                return "ok", f"{len(pages)} Seite(n) an {target} und Paperless ({mode})"
            return "ok", f"{len(pages)} Seite(n) an {target} ({mode})"
        except ScanError as err:
            keep(pdf, name)
            return err.state, str(err)
        except Exception as err:  # Dienst soll weiterlaufen
            keep(pdf, name)
            return "error", f"{type(err).__name__}: {err}"
        finally:
            shutil.rmtree(work, ignore_errors=True)


def keep(pdf, name):
    """Ein nicht zugestellter Scan geht nicht verloren."""
    if os.path.exists(pdf):
        shutil.copyfile(pdf, os.path.join("/spool", name))
        print(f"scan: PDF aufgehoben als spool/{name}", flush=True)
