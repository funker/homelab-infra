# Webcams und Drucker für OctoPrint (newton)

Drucker und zwei Webcams stecken am Pi `track`, OctoPrint läuft im CT `newton`. Die Kamerabilder soll es nur über OctoPrint geben (App und Weboberfläche).

| Was | Wo | Port |
|---|---|---|
| Logitech C920 (ustreamer) | track | 8081 |
| Logitech C270 (ustreamer) | track | 8082 |
| Drucker (ser2net, `/etc/ser2net.yaml`, schon vorher eingerichtet) | track | 20108 |
| nginx vor OctoPrint | newton | 5000 (**noch nicht eingespielt**) |

Alle drei Ports auf track sind nur für 10.1.1.240 offen.

## Dateien

| Datei | Ziel | Stand |
|---|---|---|
| `track/ustreamer@.service` | `/etc/systemd/system/` | aktiv |
| `track/c920.env`, `track/c270.env` | `/etc/ustreamer/` | aktiv |
| `track/octoprint-schutz.nft` | `/etc/nftables.d/` | aktiv |
| `track/octoprint-schutz.service` | `/etc/systemd/system/` | aktiv |
| `newton/octoprint.nginx` | `/etc/nginx/sites-available/octoprint` | **nicht eingespielt, ungetestet** |
| `newton/octoprint-nur-lokal.conf` | `/etc/systemd/system/octoprint.service.d/nur-lokal.conf` | **nicht eingespielt, ungetestet** |

Pakete auf track: `ustreamer`. Auf newton kommt `nginx-light` dazu.

## Rückweg auf track

```bash
sudo systemctl disable --now ustreamer@c920 ustreamer@c270 octoprint-schutz
```
