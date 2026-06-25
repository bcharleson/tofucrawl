#!/usr/bin/env bash
# Bootstrap a fresh Hetzner CX33 (Ubuntu 24.04) for TofuCrawl.
# Run as root on a new VPS:
#   curl -fsSL https://raw.githubusercontent.com/bcharleson/tofucrawl/main/deploy/bootstrap-server.sh | bash
# Or copy this script and run locally after SSH:
#   scp deploy/bootstrap-server.sh root@YOUR_SERVER:/root/ && ssh root@YOUR_SERVER bash bootstrap-server.sh

set -euo pipefail

TOFUCRAWL_DOMAIN="${TOFUCRAWL_DOMAIN:-}"
TOFUCRAWL_API_KEY="${TOFUCRAWL_API_KEY:-fc-tofu-$(openssl rand -hex 16)}"
REPO_URL="${REPO_URL:-https://github.com/bcharleson/tofucrawl.git}"
INSTALL_DIR="${INSTALL_DIR:-/opt/tofucrawl}"

echo "==> TofuCrawl server bootstrap"
echo "    Domain: ${TOFUCRAWL_DOMAIN:-<set TOFUCRAWL_DOMAIN>}"
echo "    API key: ${TOFUCRAWL_API_KEY}"
echo "    Install: ${INSTALL_DIR}"

export DEBIAN_FRONTEND=noninteractive

echo "==> System updates"
apt-get update -qq
apt-get upgrade -y -qq
apt-get install -y -qq curl git ufw fail2ban

echo "==> Docker"
if ! command -v docker &>/dev/null; then
  curl -fsSL https://get.docker.com | sh
  systemctl enable docker
  systemctl start docker
fi

echo "==> Caddy"
if ! command -v caddy &>/dev/null; then
  apt-get install -y -qq debian-keyring debian-archive-keyring apt-transport-https
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list
  apt-get update -qq
  apt-get install -y -qq caddy
fi

echo "==> Firewall"
ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

echo "==> Clone TofuCrawl"
if [[ ! -d "${INSTALL_DIR}/.git" ]]; then
  git clone "${REPO_URL}" "${INSTALL_DIR}"
fi
cd "${INSTALL_DIR}"

if [[ ! -f .env ]]; then
  cp deploy/.env.production.example .env
  sed -i "s/CHANGE_ME/$(openssl rand -hex 24)/g" .env
  echo ""
  echo ">>> Edit ${INSTALL_DIR}/.env with your proxy credentials and LLM keys"
fi

echo "==> Caddy config"
mkdir -p /etc/caddy
cp deploy/Caddyfile /etc/caddy/Caddyfile
cat >/etc/caddy/caddy.env <<EOF
TOFUCRAWL_DOMAIN=${TOFUCRAWL_DOMAIN:-tofucrawl.localhost}
TOFUCRAWL_API_KEY=${TOFUCRAWL_API_KEY}
EOF
systemctl enable caddy
systemctl restart caddy

echo "==> Start TofuCrawl"
chmod +x deploy/deploy.sh deploy/sync-upstream.sh
./deploy/deploy.sh

echo ""
echo "============================================"
echo " TofuCrawl bootstrap complete"
echo "============================================"
echo " API (internal): http://127.0.0.1:3002"
if [[ -n "${TOFUCRAWL_DOMAIN}" ]]; then
  echo " API (public):   https://${TOFUCRAWL_DOMAIN}"
fi
echo " API key:        ${TOFUCRAWL_API_KEY}"
echo ""
echo " Team env vars:"
echo "   export FIRECRAWL_API_URL=https://${TOFUCRAWL_DOMAIN:-YOUR_DOMAIN}"
echo "   export FIRECRAWL_API_KEY=${TOFUCRAWL_API_KEY}"
echo ""
echo " Verify:"
echo "   curl -s https://${TOFUCRAWL_DOMAIN:-127.0.0.1:3002}/v1/scrape \\"
echo "     -H 'Authorization: Bearer ${TOFUCRAWL_API_KEY}' \\"
echo "     -H 'Content-Type: application/json' \\"
echo "     -d '{\"url\":\"https://example.com\",\"formats\":[\"markdown\"]}'"
echo "============================================"
