#!/usr/bin/env bash
# Build and start TofuCrawl with production overrides.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT}"

if [[ ! -f .env ]]; then
  echo "Missing .env — copy deploy/.env.production.example to .env and edit it."
  exit 1
fi

echo "==> Building and starting TofuCrawl..."
docker compose -f docker-compose.yaml -f deploy/docker-compose.prod.yaml up -d --build

echo "==> Waiting for API health..."
for i in $(seq 1 30); do
  if curl -sf "http://127.0.0.1:${PORT:-3002}/" >/dev/null 2>&1; then
    echo "==> TofuCrawl is up on http://127.0.0.1:${PORT:-3002}"
    exit 0
  fi
  sleep 5
done

echo "WARN: API did not respond within 150s. Check: docker compose logs api"
exit 1
