#!/bin/bash
# Richtet den apt-cache (frieda) in allen laufenden LXCs und VMs ein.
# Vom Steuerrechner primus starten:  rollout.sh check   (ändert nichts)
#                                    rollout.sh apply
# Mehrfach ausführbar. Gestoppte Gäste und Vorlagen werden nur gemeldet.
set -uo pipefail
modus=${1:-check}
case $modus in check|apply) ;; *) echo "Aufruf: $0 check|apply" >&2; exit 2;; esac
hier=$(cd "$(dirname "$0")" && pwd)
dateien=$hier/../../ansible/roles/common/files
DETECT_B64=$(base64 -w0 "$dateien/apt-proxy-detect")
CONF_B64=$(base64 -w0 "$dateien/02-homelab-apt-proxy")

# Skript samt Variablen, wird per stdin in den Gast geschickt
nutzlast() {
  printf 'export DETECT_B64=%s CONF_B64=%s\nset -- %s\n' "$DETECT_B64" "$CONF_B64" "$modus"
  cat "$hier/in-gast.sh"
}

for node in tick trick; do
  echo "=== LXCs auf $node"
  while read -r id status name; do
    if [ "$status" != running ]; then echo "[$id $name] ERGEBNIS gestoppt"; continue; fi
    nutzlast | ssh "$node" "pct exec $id -- bash -s" 2>&1 | sed "s/^/[$id $name] /"
  done < <(ssh -n "$node" "pct list" | awk 'NR>1 {print $1, $2, $NF}')
  echo "=== VMs auf $node (nur Liste)"
  ssh -n "$node" "qm list"
done

echo "=== VMs per SSH"
nutzlast | ssh vmdocker "sudo bash -s" 2>&1 | sed "s/^/[vmdocker] /"
nutzlast | ssh pbs "bash -s" 2>&1 | sed "s/^/[pbs1] /"
