# TofuCrawl on Hetzner — step-by-step

## 1. Create the server

1. Sign up at [hetzner.com/cloud](https://www.hetzner.com/cloud)
2. **New Project** → **Add Server**
3. Recommended: **CX33** (4 vCPU shared, 8 GB RAM, 80 GB NVMe) — ~€8.49/mo
   - Budget option: **CX23** (2 vCPU, 4 GB) — ~€5.49/mo for dev/staging
4. Location: **Falkenstein** or **Helsinki** (cheapest EU)
5. Image: **Ubuntu 24.04**
6. Networking: enable **IPv4** (IPv6-only saves €0.50/mo but skip for first deploy)
7. SSH key: add yours
8. Create server — note the IP

## 2. Point DNS

Add an A record:

```
tofucrawl.yourdomain.com  →  YOUR_HETZNER_IP
```

## 3. Bootstrap the server

```bash
export TOFUCRAWL_DOMAIN=tofucrawl.yourdomain.com
export TOFUCRAWL_API_KEY=fc-tofu-$(openssl rand -hex 16)

scp -r deploy/ root@YOUR_HETZNER_IP:/root/tofucrawl-deploy/
ssh root@YOUR_HETZNER_IP

export TOFUCRAWL_DOMAIN=tofucrawl.yourdomain.com
export TOFUCRAWL_API_KEY=fc-tofu-your-secret
bash /root/tofucrawl-deploy/bootstrap-server.sh
```

Or clone manually:

```bash
ssh root@YOUR_HETZNER_IP
git clone https://github.com/bcharleson/tofucrawl.git /opt/tofucrawl
cd /opt/tofucrawl
cp deploy/.env.production.example .env
# Edit .env — add PROXY_SERVER, PROXY_USERNAME, PROXY_PASSWORD, LLM keys
./deploy/deploy.sh
```

## 4. Configure Caddy

```bash
cp deploy/Caddyfile /etc/caddy/Caddyfile
cat >/etc/caddy/caddy.env <<EOF
TOFUCRAWL_DOMAIN=tofucrawl.yourdomain.com
TOFUCRAWL_API_KEY=fc-tofu-your-secret
EOF
systemctl restart caddy
```

## 5. Verify

```bash
curl -s "https://tofucrawl.yourdomain.com/v1/scrape" \
  -H "Authorization: Bearer fc-tofu-your-secret" \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com","formats":["markdown"]}'
```

## 6. Team setup (local machines + CI)

```bash
export FIRECRAWL_API_URL=https://tofucrawl.yourdomain.com
export FIRECRAWL_API_KEY=fc-tofu-your-secret

npm install -g firecrawl-cli@latest
firecrawl scrape https://example.com
firecrawl setup mcp
```

## 7. Trigger.dev

Set in Trigger.dev dashboard → Project → Environment variables:

- `TOFUCRAWL_API_URL=https://tofucrawl.yourdomain.com`
- `TOFUCRAWL_API_KEY=fc-tofu-your-secret`

Deploy tasks from `~/Developer/tofucrawl-tasks`:

```bash
cd ~/Developer/tofucrawl-tasks
npm run deploy
```

## 8. Stay synced with upstream

Weekly on the server or locally:

```bash
cd /opt/tofucrawl
./deploy/sync-upstream.sh
./deploy/deploy.sh
```

## Cost summary

| Item | Monthly |
|------|---------|
| Hetzner CX33 | ~€8.49 (~$9) |
| Domain | ~$1 |
| Rotating proxy (Evomi/Bright Data) | usage-based |
| LLM API | usage-based |

**Total fixed: ~$10/mo** + proxy/LLM usage.
