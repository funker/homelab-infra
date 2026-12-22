#!/usr/bin/env bash
# Richtet einen Steuerrechner (WSL Ubuntu oder Debian-LXC) für homelab-infra ein.
# Idempotent, kann mehrfach laufen. Aufruf im Repo-Ordner:
#   ./scripts/setup-steuerrechner.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== Pakete"
sudo apt-get update -qq
sudo apt-get install -y -qq age jq curl unzip git make pipx python3-venv

echo "== Ansible (pipx)"
pipx ensurepath >/dev/null
pipx install --include-deps ansible >/dev/null 2>&1 || pipx upgrade ansible
pipx inject ansible ansible-lint >/dev/null 2>&1 || true
export PATH="$HOME/.local/bin:$PATH"
ansible-galaxy collection install -r ansible/requirements.yml -p ansible/collections

echo "== OpenTofu (offizielles Installationsskript, deb-Paket)"
if ! command -v tofu >/dev/null; then
  curl -fsSL https://get.opentofu.org/install-opentofu.sh -o /tmp/install-opentofu.sh
  sh /tmp/install-opentofu.sh --install-method deb
fi

echo "== SOPS"
if ! command -v sops >/dev/null; then
  v=$(curl -fsSL https://api.github.com/repos/getsops/sops/releases/latest | jq -r .tag_name)
  curl -fsSLo /tmp/sops.deb "https://github.com/getsops/sops/releases/download/$v/sops_${v#v}_amd64.deb"
  sudo apt-get install -y -qq /tmp/sops.deb
fi

echo "== age-Schlüssel"
keyfile="$HOME/.config/sops/age/keys.txt"
if [ ! -f "$keyfile" ]; then
  mkdir -p "$(dirname "$keyfile")"
  age-keygen -o "$keyfile"
  chmod 600 "$keyfile"
  echo ">>> NEU: Inhalt von $keyfile jetzt als sichere Notiz in LastPass ablegen"
  echo ">>>      (Name: 'Homelab age-Schlüssel'). Ohne ihn sind alle Secrets verloren."
fi
pub=$(grep -o 'age1[0-9a-z]*' "$keyfile" | head -1)
if grep -q AGE_PUBLIC_KEY .sops.yaml; then
  sed -i "s/AGE_PUBLIC_KEY/$pub/" .sops.yaml
  echo "   .sops.yaml auf $pub gesetzt (bitte committen)"
fi

echo "== SSH-Schlüssel für Ansible"
if [ ! -f "$HOME/.ssh/ansible_homelab" ]; then
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  ssh-keygen -t ed25519 -N "" -C "ansible@$(hostname)" -f "$HOME/.ssh/ansible_homelab"
fi
grep -q 'ansible_homelab' "$HOME/.ssh/config" 2>/dev/null || cat >> "$HOME/.ssh/config" <<CFG

# homelab-infra: Ansible-Service-User
Host 10.1.1.* 144.24.185.56
  IdentityFile ~/.ssh/ansible_homelab
  IdentitiesOnly no
CFG

echo "== pre-commit"
pipx install pre-commit >/dev/null 2>&1 || true
pre-commit install >/dev/null

echo
echo "Fertig. Versionen:"
ansible --version | head -1; tofu version | head -1; sops --version | head -1; age --version
