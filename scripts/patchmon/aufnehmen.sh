#!/usr/bin/env bash
# Meldet eine Linux-Maschine in PatchMon an und installiert den Agent.
# Auf primus: aufnehmen.sh <ssh-alias mit root> [Anzeigename]
# Token: PATCHMON_TOKEN_KEY und PATCHMON_TOKEN_SECRET in ~/.homelab.env.
# Schlüssel gehen nur über Dateien und stdin, nie über Befehlszeilen.
set -euo pipefail

ziel="${1:?Aufruf: aufnehmen.sh <ssh-alias> [Anzeigename]}"
name="${2:-$ziel}"
server=http://10.1.1.64:3000
# shellcheck disable=SC1090
source ~/.homelab.env
: "${PATCHMON_TOKEN_KEY:?fehlt in ~/.homelab.env}" "${PATCHMON_TOKEN_SECRET:?fehlt in ~/.homelab.env}"

if ssh "$ziel" 'test -e /etc/patchmon/config.yml'; then
  echo "$ziel hat schon einen Agent." >&2
  exit 1
fi

umask 077
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
printf 'X-Auto-Enrollment-Key: %s\nX-Auto-Enrollment-Secret: %s\n' \
  "$PATCHMON_TOKEN_KEY" "$PATCHMON_TOKEN_SECRET" >"$tmp/token"
curl -fsS -H @"$tmp/token" -H 'Content-Type: application/json' \
  -d "{\"friendly_name\":\"$name\"}" "$server/api/v1/auto-enrollment/enroll" >"$tmp/host.json"
python3 -c 'import json,sys
d=json.load(open(sys.argv[1])); h=d.get("host",d)
print("X-API-ID: %s\nX-API-KEY: %s" % (h["api_id"],h["api_key"]))' "$tmp/host.json" >"$tmp/api"

curl -fsS -H @"$tmp/api" "$server/api/v1/hosts/install" >"$tmp/install.sh"
ssh "$ziel" 'umask 077; cat >/root/patchmon-install.sh && sh /root/patchmon-install.sh; rc=$?; rm -f /root/patchmon-install.sh; exit $rc' <"$tmp/install.sh"
ssh "$ziel" 'systemctl is-active patchmon-agent && patchmon-agent ping'
