#!/usr/bin/env bash
# Erzeugt tofu/cloudflare/imports.tf mit import-Blöcken für alle DNS-Einträge
# der Zone. Aufruf (Token kommt aus den SOPS-Secrets):
#   sops exec-env secrets/tofu.sops.env scripts/cf-imports.sh webdesjan.de
set -euo pipefail
zone_name=${1:-webdesjan.de}
api=https://api.cloudflare.com/client/v4
auth=(-H "Authorization: Bearer ${CLOUDFLARE_API_TOKEN:?CLOUDFLARE_API_TOKEN fehlt}")

zone_id=$(curl -fsS "${auth[@]}" "$api/zones?name=$zone_name" | jq -r '.result[0].id')
out=$(dirname "$0")/../tofu/cloudflare/imports.tf

{
  echo "# Generiert von scripts/cf-imports.sh am $(date +%F) für $zone_name"
  page=1
  while :; do
    resp=$(curl -fsS "${auth[@]}" "$api/zones/$zone_id/dns_records?per_page=100&page=$page")
    echo "$resp" | jq -r --arg z "$zone_id" '
      .result[] |
      # Ressourcenname: typ_name, nur [a-z0-9_]
      ( (.type + "_" + (.name | sub("\\.?" + "'"$zone_name"'" + "$"; "") | if . == "" then "apex" else . end))
        | ascii_downcase | gsub("[^a-z0-9]+"; "_") ) as $n |
      "import {\n  to = cloudflare_dns_record.\($n)\n  id = \"\($z)/\(.id)\"\n}\n"'
    total=$(echo "$resp" | jq '.result_info.total_pages')
    [ "$page" -ge "$total" ] && break
    page=$((page + 1))
  done
} > "$out"
echo "Geschrieben: $out"
echo "Doppelte Namen (z. B. mehrere MX/TXT) bitte von Hand eindeutig machen:"
grep -o 'cloudflare_dns_record\.[a-z0-9_]*' "$out" | sort | uniq -d || true
