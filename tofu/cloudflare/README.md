# tofu/cloudflare

DNS-Einträge der Zone webdesjan.de.

1. `sops exec-env secrets/tofu.sops.env scripts/cf-imports.sh webdesjan.de`
   schreibt `imports.tf` mit allen vorhandenen Einträgen.
2. `make init T=cloudflare`, dann
   `sops exec-env secrets/tofu.sops.env 'tofu -chdir=tofu/cloudflare plan -generate-config-out=dns.tf'`
3. `dns.tf` prüfen, bis `make plan T=cloudflare` keine Änderungen mehr zeigt, dann `make apply T=cloudflare`.

Danach werden DNS-Einträge nur noch hier geändert, nicht mehr im Dashboard.
