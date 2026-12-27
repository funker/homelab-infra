#!/usr/bin/env bash
# Richtet den Uptime-Kuma-MCP auf primus ein. Als jan ausführen, mehrfach ausführbar.
set -euo pipefail
NODE=v22.24.0
PAKET=@davidfuchs/mcp-uptime-kuma@0.18.0
hier=$(cd "$(dirname "$0")" && pwd)
opt="$HOME/.local/opt"
mkdir -p "$opt/mcp-uptime-kuma" "$HOME/.local/bin" "$HOME/.config/systemd/user"

if [ ! -x "$opt/node-$NODE-linux-x64/bin/node" ]; then
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/node-$NODE-linux-x64.tar.xz" "https://nodejs.org/dist/$NODE/node-$NODE-linux-x64.tar.xz"
  curl -fsSL -o "$tmp/SHASUMS256.txt" "https://nodejs.org/dist/$NODE/SHASUMS256.txt"
  (cd "$tmp" && sha256sum --check --ignore-missing SHASUMS256.txt)
  tar -xJf "$tmp/node-$NODE-linux-x64.tar.xz" -C "$opt"
  rm -rf "$tmp"
fi
ln -sfn "node-$NODE-linux-x64" "$opt/node"
export PATH="$opt/node/bin:$PATH"

npm install --prefix "$opt/mcp-uptime-kuma" --save-exact --ignore-scripts --no-fund "$PAKET"
install -m 755 "$hier/mcp-uptime-kuma.sh" "$HOME/.local/bin/mcp-uptime-kuma"
install -m 644 "$hier/kuma-tunnel.service" "$HOME/.config/systemd/user/kuma-tunnel.service"
systemctl --user daemon-reload
systemctl --user enable --now kuma-tunnel.service
claude mcp get uptime-kuma >/dev/null 2>&1 ||
  claude mcp add --scope user uptime-kuma -- "$HOME/.local/bin/mcp-uptime-kuma"
