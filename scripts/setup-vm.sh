#!/usr/bin/env bash
# ==============================================================================
# VELORA Cloud VM Bootstrap Script (Ubuntu 22.04 / 24.04 - Oracle Cloud / VPS)
# Installs Docker Engine, Docker Compose plugin, Caddy HTTPS reverse proxy,
# configures 4GB swap, and locks firewall down to SSH (22), HTTP (80), HTTPS (443).
# ==============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo bash scripts/setup-vm.sh"
  exit 1
fi

echo "=== 1. Updating system packages ==="
apt-get update && apt-get upgrade -y
apt-get install -y ca-certificates curl gnupg lsb-release ufw git openssl

echo "=== 2. Configuring 4GB Swap (OOM protection for 11 containers) ==="
if ! swapon --show | grep -q '/swapfile'; then
  fallocate -l 4G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo "=== 3. Installing Docker Engine & Compose Plugin ==="
if ! command -v docker >/dev/null 2>&1; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
    $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
  apt-get update
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi

if id "ubuntu" >/dev/null 2>&1; then
  usermod -aG docker ubuntu
fi

echo "=== 4. Installing Caddy Reverse Proxy ==="
if ! command -v caddy >/dev/null 2>&1; then
  apt-get install -y debian-keyring debian-archive-keyring apt-transport-https
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list
  apt-get update
  apt-get install -y caddy
fi
mkdir -p /var/log/caddy && chown -R caddy:caddy /var/log/caddy

echo "=== 5. Hardening Firewall (Only 22, 80, 443 allowed) ==="
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp comment 'SSH'
ufw allow 80/tcp comment 'HTTP (ACME + Redirect)'
ufw allow 443/tcp comment 'HTTPS (Caddy)'
ufw --force enable

# Oracle Cloud Ubuntu images often have default iptables REJECT rules blocking 80/443
if iptables -L INPUT -n --line-numbers | grep -q "REJECT"; then
  iptables -I INPUT 6 -m state --state NEW -p tcp --dport 80 -j ACCEPT || true
  iptables -I INPUT 6 -m state --state NEW -p tcp --dport 443 -j ACCEPT || true
  if command -v netfilter-persistent >/dev/null 2>&1; then
    netfilter-persistent save || true
  fi
fi

echo "=== Setup complete! Log out and back in for docker group membership. ==="
