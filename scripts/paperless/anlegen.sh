#!/usr/bin/env bash
# Legt baptist (CT 10021, Paperless-ngx) mit dem Docker-Skript von
# community-scripts.org an. Als root auf trick.
#   SSH_PUBKEY="ssh-ed25519 AAAA... jan" ./anlegen.sh
# Danach: compose/baptist/ nach /opt/paperless kopieren.
set -euo pipefail
: "${SSH_PUBKEY:?SSH_PUBKEY fehlt}"
CTID=10021
IP=10.1.1.21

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
export var_os=debian var_version=13 var_unprivileged=1
export var_ctid="$CTID" var_hostname=baptist
export var_cpu=4 var_ram=4096 var_disk=32
export var_brg=vmbr0 var_net="${IP}/24" var_gateway=10.1.1.1 var_ns=10.1.1.248
export var_ipv6_method=none var_timezone=Europe/Berlin
export var_container_storage=ssd-fast var_template_storage=local
export var_ssh=yes var_ssh_authorized_key="$SSH_PUBKEY"
export var_tags="docker;1.21"
export var_docker_socket=n var_docker_compose=y var_docker_portainer=n var_docker_portainer_agent=n

bash -c "$(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/ct/docker.sh)"

pct set "$CTID" --onboot 1
pct config "$CTID"

# Replikation nach tick und Proxmox-HA, wie bisher als Teil von vmdocker
pvesr create-local-job "${CTID}-0" tick --schedule '*/30'
ha-manager add "ct:${CTID}" --state started --max_restart 3 --comment "Paperless HA"
