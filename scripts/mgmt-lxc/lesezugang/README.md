# Nur lesende Zugänge für Claude auf primus

Eingerichtet am 24.12.2026. Die Dateien hier sind Kopien dessen, was läuft.

| Datei | Ziel |
|---|---|
| `compose.yaml` | vmdocker, `/opt/socket-proxy/` (`sudo docker compose up -d`) |
| `docker-tunnel.service` | primus, `/etc/systemd/system/` |
| `managed-settings.json` | primus, `/etc/claude-code/` |

## Neu einrichten

1. primus, als jan: `curl -LsSf https://astral.sh/uv/install.sh | sh`
2. tick, als root (Token wird nur einmal angezeigt):

   ```bash
   pveum user add mcp@pve --comment "Claude MCP, nur lesen"
   pveum acl modify / --users mcp@pve --roles PVEAuditor
   pveum user token add mcp@pve readonly --privsep 1
   pveum acl modify / --tokens 'mcp@pve!readonly' --roles PVEAuditor
   ```

3. primus, als jan:

   ```bash
   read -rs TOKEN
   claude mcp add proxmox --scope user --transport stdio \
     --env PROXMOX_HOST=10.1.1.6 --env PROXMOX_USER=mcp@pve \
     --env PROXMOX_TOKEN_NAME=readonly --env PROXMOX_TOKEN_VALUE="$TOKEN" \
     --env PROXMOX_READ_ONLY=true --env PROXMOX_DISABLE_RAW_API=true \
     --env PROXMOX_VERIFY_SSL=0 -- ~/.local/bin/uvx proxmox-mcp-server@1.4.4
   claude mcp add --scope user --transport http context7 https://mcp.context7.com/mcp
   ssh-keygen -t ed25519 -N "" -C claude-tunnel@primus -f ~/.ssh/id_ed25519_tunnel
   ```

4. vmdocker: Proxy starten, Benutzer `claude-tunnel` mit Shell `/usr/sbin/nologin`,
   in dessen `authorized_keys` vor den öffentlichen Schlüssel:
   `from="10.1.1.74",restrict,port-forwarding,permitopen="127.0.0.1:2378"`
5. primus: die beiden Dateien kopieren, `systemctl enable --now docker-tunnel`.
6. `~/.homelab.env` (Rechte 600) mit `TECHNITIUM_THOMAS_URL`, `TECHNITIUM_THOMAS_TOKEN`,
   `TECHNITIUM_LUDWIG_URL`, `TECHNITIUM_LUDWIG_TOKEN`, `TRAEFIK_URL`.
