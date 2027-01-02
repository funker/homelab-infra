#!/usr/bin/env bash
# Richtet den Management-LXC ein: Benutzer, SSH, Werkzeuge, Claude Code.
# Läuft als root im Container, idempotent:
#   ssh root@10.1.1.74 'bash -s' < scripts/mgmt-lxc/2-einrichten.sh
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
USER_NAME="${USER_NAME:-jan}"
ARCH="$(dpkg --print-architecture)"

echo "== Pakete"
apt-get update -qq
apt-get install -y -qq sudo openssh-server ca-certificates curl wget gnupg \
  git tmux vim htop ncdu tree unzip zip rsync make jq ripgrep fzf fd-find \
  bash-completion shellcheck age pipx python3-venv \
  dnsutils iputils-ping mtr-tiny nmap tcpdump iperf3 netcat-openbsd whois \
  unattended-upgrades

echo "== Benutzer $USER_NAME"
id "$USER_NAME" >/dev/null 2>&1 || useradd -m -s /bin/bash "$USER_NAME"
printf '%s ALL=(ALL) NOPASSWD: ALL\n' "$USER_NAME" >"/etc/sudoers.d/$USER_NAME"
chmod 440 "/etc/sudoers.d/$USER_NAME"
visudo -cf "/etc/sudoers.d/$USER_NAME" >/dev/null
home="$(getent passwd "$USER_NAME" | cut -d: -f6)"
install -d -m 700 -o "$USER_NAME" -g "$USER_NAME" "$home/.ssh"
if [ ! -s "$home/.ssh/authorized_keys" ]; then
  install -m 600 -o "$USER_NAME" -g "$USER_NAME" /root/.ssh/authorized_keys "$home/.ssh/authorized_keys"
fi

echo "== SSH nur mit Schlüssel"
cat >/etc/ssh/sshd_config.d/10-homelab.conf <<'CFG'
# homelab-infra: scripts/mgmt-lxc/2-einrichten.sh (gleiche Werte wie Rolle common)
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
CFG
sshd -t
systemctl reload ssh 2>/dev/null || systemctl restart ssh

echo "== Automatische Sicherheitsupdates"
cat >/etc/apt/apt.conf.d/20auto-upgrades <<'CFG'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
CFG

echo "== Paketquellen: GitHub CLI, Docker CLI"
install -d -m 755 /etc/apt/keyrings
curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli.gpg
echo "deb [arch=$ARCH signed-by=/etc/apt/keyrings/githubcli.gpg] https://cli.github.com/packages stable main" \
  >/etc/apt/sources.list.d/github-cli.list
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
# shellcheck disable=SC1091
echo "deb [arch=$ARCH signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  >/etc/apt/sources.list.d/docker.list
chmod 644 /etc/apt/keyrings/*
apt-get update -qq
# Nur die Docker-Befehle, kein Docker-Dienst: gesteuert wird vmdocker per SSH.
apt-get install -y -qq --no-install-recommends gh docker-ce-cli docker-compose-plugin

echo "== OpenTofu"
if ! command -v tofu >/dev/null; then
  curl -fsSL https://get.opentofu.org/install-opentofu.sh -o /tmp/install-opentofu.sh
  sh /tmp/install-opentofu.sh --install-method deb
  rm -f /tmp/install-opentofu.sh
fi

echo "== SOPS und yq"
latest() { curl -fsSL "https://api.github.com/repos/$1/releases/latest" | jq -r .tag_name; }
if ! command -v sops >/dev/null; then
  v="$(latest getsops/sops)"
  curl -fsSLo /tmp/sops.deb "https://github.com/getsops/sops/releases/download/$v/sops_${v#v}_${ARCH}.deb"
  apt-get install -y -qq /tmp/sops.deb
  rm -f /tmp/sops.deb
fi
if ! command -v yq >/dev/null; then
  v="$(latest mikefarah/yq)"
  curl -fsSLo /usr/local/bin/yq "https://github.com/mikefarah/yq/releases/download/$v/yq_linux_${ARCH}"
  chmod 755 /usr/local/bin/yq
fi

echo "== Werkzeuge für $USER_NAME: Ansible, pre-commit, Claude Code, SSH-Schlüssel"
sudo -iu "$USER_NAME" bash -s <<'USERPART'
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
pipx ensurepath >/dev/null
command -v ansible >/dev/null || pipx install --include-deps ansible
command -v ansible-lint >/dev/null || pipx inject --include-apps ansible ansible-lint
command -v pre-commit >/dev/null || pipx install pre-commit
command -v claude >/dev/null || curl -fsSL https://claude.ai/install.sh | bash

[ -f ~/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -C "$USER@$(hostname)" -f ~/.ssh/id_ed25519
if [ ! -f ~/.ssh/config ]; then
  cat >~/.ssh/config <<'CFG'
# Homelab. Anmeldung: weitergereichter Schlüssel von WS-Jan (Agent),
# sonst der eigene Schlüssel dieses Containers.
Host tick
  HostName 10.1.1.6
  User root
Host trick
  HostName 10.1.1.7
  User root
Host track
  HostName 10.1.1.9
  User jan
Host vmdocker
  HostName 10.1.1.102
  User jan
Host homeassistant
  HostName 10.1.1.90
  User root
Host pihole
  HostName 10.1.1.248
  User root
Host pbs
  HostName 10.1.1.5
  User root
Host donald
  HostName 10.1.1.66
  User root
# oeffentliche Adresse: auf der NetBird-Adresse antwortet NetBirds SSH-Server
Host oracleolaf
  HostName 144.24.185.56
  User jan
Host victor
  HostName 10.1.1.32
  User root
Host thomas
  HostName 10.1.1.62
  User root
Host pammy
  HostName 10.1.1.71
  User root
Host newton
  HostName 10.1.1.240
  User root
Host frieda
  HostName 10.1.1.31
  User root
Host millie
  HostName 10.1.1.42
  User root
Host ludwig
  HostName 10.1.1.63
  User root
Host helferlein
  HostName 10.1.1.64
  User root
Host alfons
  HostName 10.1.1.67
  User root
Host tammy
  HostName 10.1.1.72
  User root
Host daniel
  HostName 10.1.1.73
  User root
Host am-nas-1
  HostName 10.1.1.241
  User jan
Host am-nas-4
  HostName 10.1.1.242
  User jan
# Fremde NAS: nur über NetBird. primus hat kein /dev/net/tun, NetBird läuft im
# Userspace-Modus mit SOCKS5 auf 127.0.0.1:1080. Namen gehen darin nicht, daher IPs.
Host ha-nas-1
  HostName 100.88.39.136
  User jamundse
  ProxyCommand nc -x 127.0.0.1:1080 -X 5 %h %p
Host am-nas-3
  HostName 100.88.176.248
  User jamundse
  ProxyCommand nc -x 127.0.0.1:1080 -X 5 %h %p
Host am-nas-2
  HostName 100.88.150.244
  User jamundse
  ProxyCommand nc -x 127.0.0.1:1080 -X 5 %h %p
CFG
  chmod 600 ~/.ssh/config
fi
docker context inspect vmdocker >/dev/null 2>&1 ||
  docker context create vmdocker --docker "host=ssh://vmdocker" >/dev/null
USERPART

echo "== NetBird (nur ausgehend, für SSH auf die fremden NAS)"
# Ohne /dev/net/tun (unprivilegierter LXC): Userspace-Netz mit SOCKS5 auf localhost.
install -d /etc/systemd/system/netbird.service.d
cat >/etc/systemd/system/netbird.service.d/netstack.conf <<'CFG'
[Service]
Environment=NB_USE_NETSTACK_MODE=true
Environment=NB_SOCKS5_LISTENER_ADDRESS=127.0.0.1
Environment=NB_SOCKS5_LISTENER_PORT=1080
CFG
curl -fsSL https://pkgs.netbird.io/debian/public.key |
  gpg --dearmor --yes -o /usr/share/keyrings/netbird-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/netbird-archive-keyring.gpg] https://pkgs.netbird.io/debian stable main" \
  >/etc/apt/sources.list.d/netbird.list
apt-get update -qq
apt-get install -y -qq netbird
# Anmelden einmalig von Hand, Setup-Key mit Gruppe "Steuerrechner":
#   sudo netbird up --setup-key-file <datei> --disable-dns --disable-client-routes \
#     --disable-server-routes --block-inbound

echo "== Dotfiles (wie Ansible-Rolle dotfiles)"
apt-get install -y -qq stow
if ! command -v fastfetch >/dev/null; then
  curl -fsSLo /tmp/fastfetch.deb "https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-${ARCH/arm64/aarch64}.deb"
  apt-get install -y -qq /tmp/fastfetch.deb
  rm -f /tmp/fastfetch.deb
fi
[ -x /usr/local/bin/starship ] || curl -fsSL https://starship.rs/install.sh | sh -s -- --yes >/dev/null
sudo -iu "$USER_NAME" bash -s <<'USERPART'
set -euo pipefail
[ -d ~/dotfiles ] || git clone -q https://github.com/funker/dotfiles.git ~/dotfiles
for f in .bashrc .bash_aliases .gitconfig; do
  if [ -f "$f" ] && [ ! -L "$f" ]; then mv "$f" "$f.vor-dotfiles"; fi
done
# --no-folding: sonst wird ~/.local selbst ein Link ins Repo
stow --no-folding --ignore=cloud-init.json --ignore=terminal.json --target="$HOME" --dir="$HOME/dotfiles" .
USERPART

echo "== Remote Control als Dienst"
# Startet erst nach der einmaligen Anmeldung: claude öffnen und in
# ~/homelab-infra "claude remote-control" von Hand bestätigen.
loginctl enable-linger "$USER_NAME"
sudo -iu "$USER_NAME" bash -s <<'USERPART'
set -euo pipefail
mkdir -p ~/.config/systemd/user
cat >~/.config/systemd/user/claude-remote-control.service <<'UNIT'
[Unit]
Description=Claude Code Remote Control (primus)
StartLimitIntervalSec=0

[Service]
WorkingDirectory=%h/homelab-infra
# sonst finden Sitzungen ansible und claude nicht
Environment=PATH=%h/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ExecStart=%h/.local/bin/claude remote-control --name primus --spawn=same-dir
Restart=on-failure
RestartSec=30

[Install]
WantedBy=default.target
UNIT
export XDG_RUNTIME_DIR="/run/user/$(id -u)"
systemctl --user daemon-reload
systemctl --user enable claude-remote-control
USERPART

echo
echo "== Versionen"
sudo -iu "$USER_NAME" bash -s <<'USERPART'
export PATH="$HOME/.local/bin:$PATH"
for c in "ansible --version" "ansible-lint --version" "tofu version" "sops --version" \
  "age --version" "gh --version" "docker --version" "yq --version" "pre-commit --version" "claude --version"; do
  printf '%-24s ' "$c"; $c 2>&1 | head -1
done
echo "Öffentlicher Schlüssel: $(cat ~/.ssh/id_ed25519.pub)"
USERPART
