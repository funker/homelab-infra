#!/usr/bin/env bash
# Legt den Management-LXC mit dem Ubuntu-Skript von community-scripts.org an.
# Läuft als root auf einem Proxmox-Node. Der öffentliche SSH-Schlüssel, der sich
# später anmelden darf, wird übergeben:
#   SSH_PUBKEY="ssh-ed25519 AAAA... jan" ./1-anlegen.sh
# Werte lassen sich per Umgebungsvariable überschreiben, z. B. RAM=8192.
set -euo pipefail

: "${SSH_PUBKEY:?SSH_PUBKEY fehlt (öffentlicher Schlüssel von WS-Jan)}"
CTID="${CTID:-10074}"
NAME="${NAME:-primus}"
IP="${IP:-10.1.1.74}"
GATEWAY="${GATEWAY:-10.1.1.1}"
DNS="${DNS:-10.1.1.248}"
CORES="${CORES:-2}"
RAM="${RAM:-4096}"
DISK="${DISK:-32}"
STORAGE="${STORAGE:-ssd-fast}"
TEMPLATE_STORAGE="${TEMPLATE_STORAGE:-local}"

# Das community-Skript weicht bei belegter ID still auf eine andere aus,
# deshalb hier vorher hart prüfen.
if pvesh get /cluster/resources --type vm --output-format json 2>/dev/null |
  grep -qE "\"vmid\":\"?${CTID}\"?[,}]"; then
  echo "ID ${CTID} ist im Cluster schon vergeben." >&2
  exit 1
fi
if ping -c 2 -W 1 "$IP" >/dev/null 2>&1; then
  echo "IP ${IP} antwortet schon, bitte andere wählen." >&2
  exit 1
fi

export TERM="${TERM:-xterm}"
export mode=generated PHS_SILENT=1
export var_os=ubuntu var_version=24.04 var_unprivileged=1
export var_ctid="$CTID" var_hostname="$NAME"
export var_cpu="$CORES" var_ram="$RAM" var_disk="$DISK"
export var_brg=vmbr0 var_net="${IP}/24" var_gateway="$GATEWAY" var_ns="$DNS"
export var_ipv6_method=none var_timezone=Europe/Berlin
export var_container_storage="$STORAGE" var_template_storage="$TEMPLATE_STORAGE"
export var_ssh=yes var_ssh_authorized_key="$SSH_PUBKEY"
export var_tags="mgmt"

bash -c "$(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/ct/ubuntu.sh)"

pct set "$CTID" --onboot 1
pct config "$CTID"
