# Webcams und Drucker für OctoPrint (newton)

Drucker und zwei Webcams stecken am Pi `track`, OctoPrint läuft im CT `newton`. Die Kamerabilder soll es nur über OctoPrint geben (App und Weboberfläche).

| Was | Wo | Port |
|---|---|---|
| Logitech C920 (ustreamer) | track | 8081 |
| Logitech C270 (ustreamer) | track | 8082 |
| Drucker (ser2net, `/etc/ser2net.yaml`, schon vorher eingerichtet) | track | 20108 |
| nginx vor OctoPrint | newton | 5000  |

Alle drei Ports auf track sind nur für 10.1.1.240 offen.

## Dateien

| Datei | Ziel | Stand |
|---|---|---|
| `track/ustreamer@.service` | `/etc/systemd/system/` | aktiv |
| `track/c920.env`, `track/c270.env` | `/etc/ustreamer/` | aktiv |
| `track/octoprint-schutz.nft` | `/etc/nftables.d/` | aktiv |
| `track/octoprint-schutz.service` | `/etc/systemd/system/` | aktiv |
| `newton/octoprint.nginx` | `/etc/nginx/sites-available/octoprint` | aktiv |
| `newton/octoprint-nur-lokal.conf` | `/etc/systemd/system/octoprint.service.d/nur-lokal.conf` | aktiv |

Pakete: `ustreamer` auf track, `nginx-light` auf newton (Standardseite in `sites-enabled` entfernt).

## Einstellungen in OctoPrint

Plugin [MultiCam](https://github.com/mikedmor/OctoPrint_MultiCam) 0.4.4, das mitgelieferte „Classic Webcam“ ist deaktiviert. Zwei Profile, Standard- und Snapshot-Kamera ist `multicam/C920`:

| Name | Stream (für den Browser) | Snapshot (von newton selbst) |
|---|---|---|
| C920 | `/webcam/c920/stream` | `http://10.1.1.9:8081/snapshot` |
| C270 | `/webcam/c270/stream` | `http://10.1.1.9:8082/snapshot` |

## Rückweg auf track

```bash
sudo systemctl disable --now ustreamer@c920 ustreamer@c270 octoprint-schutz
```

## Rückweg auf newton

```bash
rm /etc/nginx/sites-enabled/octoprint /etc/systemd/system/octoprint.service.d/nur-lokal.conf
systemctl disable --now nginx && systemctl daemon-reload && systemctl restart octoprint
```

Danach in OctoPrint MultiCam deinstallieren und „Classic Webcam“ wieder aktivieren.
