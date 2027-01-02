---
name: neuer-lxc
description: Neuen LXC-Container im Proxmox-Cluster planen, anlegen und dokumentieren. Nutzen, wenn ein neuer Dienst einen eigenen Container bekommen soll.
---
# Neuer LXC

1. **Name und Adresse wählen.** Name aus Entenhausen, siehe `uebersicht/namensschema.md` im Repo funker/docs. Regel: ID 100xx gehört zu 10.1.1.xx. Freier Bereich für VMs und LXCs: .10 bis .99.
2. **Frei?** ID: `ssh tick pvesh get /cluster/resources --type vm`. Adresse: `ping` und `ssh tick ip neigh`. Eine stumme Adresse kann einem ausgeschalteten Gerät gehören, deshalb auch das Namensschema lesen.
3. **Node wählen.** `ssh tick free -m` und `ssh trick free -m`, dazu `pvesm status`. Platten auf `ssd-fast`, Vorlagen auf `local`.
4. **Plan zeigen und auf Jans Ja warten:** Name, ID, Adresse, Node, Kerne, RAM, Platte, Skriptquelle.
5. **Anlegen.** Mit community-scripts wie in `scripts/mgmt-lxc/1-anlegen.sh` (`mode=generated` und `var_*`). Unprivilegiert, Autostart an.
6. **Eintragen:** Import-Block in `tofu/proxmox/imports.tf`, Host in `ansible/inventory/hosts.yml`, `Host`-Eintrag in `~/.ssh/config`.
7. **Dotfiles einrichten.** Jans Shell-Umgebung gehört auf jede VM und jeden LXC: `ansible-playbook playbooks/dotfiles.yml -l <name>` (Rolle `dotfiles`, für root und, wo vorhanden, jan). Der Host muss im Inventar in `linux` oder `log_versand` stehen.
8. **Apt-cache eintragen.** Von primus: `scripts/apt-proxy/rollout.sh apply` (mehrfach ausführbar).
9. **DNS** in Technitium auf `thomas`: A- und PTR-Eintrag, Regeln in `systeme/netz.md`, „DNS-Einträge“.
10. **PatchMon:** von primus `scripts/patchmon/aufnehmen.sh <ssh-alias>`, siehe `systeme/patchmon.md`.
11. **Dienst einbinden:** Hat der neue Container eine Weboberfläche oder soll er überwacht werden, weiter mit dem Skill `neuer-dienst` (Route, Anmeldung, Homepage, Uptime Kuma, Backup).
12. **Dokumentieren** mit dem Skill `doku-schreiben`: Namensschema, `systeme/proxmox.md`, Protokoll.

Bestehende Gäste dabei nicht verändern.
