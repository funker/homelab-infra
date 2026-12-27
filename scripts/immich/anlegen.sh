#!/usr/bin/env bash
# Legt dorette (CT 10020, Immich) mit dem Skript von community-scripts.org an.
# Als root auf tick. Danach nas-mounts.sh laufen lassen.
#   SSH_PUBKEY="ssh-ed25519 AAAA... jan" ./anlegen.sh
set -euo pipefail
: "${SSH_PUBKEY:?SSH_PUBKEY fehlt}"
CTID=10020
IP=10.1.1.20

# Das community-Skript weicht bei belegter ID still auf eine andere aus.
if pvesh get /cluster/resources --type vm --output-format json | grep -qE "\"vmid\":\"?${CTID}\"?[,}]"; then
  echo "ID ${CTID} ist schon vergeben." >&2
  exit 1
fi
if ping -c 2 -W 1 "$IP" >/dev/null 2>&1; then
  echo "IP ${IP} antwortet schon." >&2
  exit 1
fi

export TERM="${TERM:-xterm}" mode=generated PHS_SILENT=1
export var_os=debian var_version=13 var_unprivileged=1 var_gpu=yes
export var_ctid="$CTID" var_hostname=dorette
export var_cpu=4 var_ram=6144 var_disk=200
export var_brg=vmbr0 var_net="${IP}/24" var_gateway=10.1.1.1 var_ns=10.1.1.248
export var_ipv6_method=none var_timezone=Europe/Berlin
export var_container_storage=ssd-fast var_template_storage=local
export var_ssh=yes var_ssh_authorized_key="$SSH_PUBKEY"
export var_tags="photos;1.20"
export var_immich_ml_type=1

bash -c "$(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/ct/immich.sh)"

pct set "$CTID" --onboot 1
pct config "$CTID"
