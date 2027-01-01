#!/usr/bin/env bash
# Legt gundel (CT 10033, zweiter Traefik) mit dem Debian-Skript von
# community-scripts.org an. Als root auf trick. AUTHORIZED_KEYS ist eine Datei
# mit den Schlüsseln, die sich als root anmelden dürfen.
#   AUTHORIZED_KEYS=/root/gundel.keys ./anlegen.sh
# Danach: ansible-playbook playbooks/traefik-fallback.yml
set -euo pipefail
: "${AUTHORIZED_KEYS:?AUTHORIZED_KEYS fehlt}"
CTID=10033
IP=10.1.1.33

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
export var_ctid="$CTID" var_hostname=gundel
export var_cpu=1 var_ram=512 var_disk=4
export var_brg=vmbr0 var_net="${IP}/24" var_gateway=10.1.1.1 var_ns=10.1.1.248
export var_ipv6_method=none var_timezone=Europe/Berlin
export var_container_storage=ssd-fast var_template_storage=local
export var_ssh=yes var_ssh_authorized_key="$(head -1 "$AUTHORIZED_KEYS")"
export var_tags="traefik;1.33"

bash -c "$(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/ct/debian.sh)"

pct push "$CTID" "$AUTHORIZED_KEYS" /root/.ssh/authorized_keys --perms 0600
pct set "$CTID" --onboot 1
pct config "$CTID"
