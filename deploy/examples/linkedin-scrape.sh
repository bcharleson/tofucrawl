#!/usr/bin/env bash
# Example: scrape a LinkedIn profile via TofuCrawl with session cookies.
#
# Prerequisites:
#   1. TofuCrawl running with PROXY_SERVER configured (residential/sticky)
#   2. Valid li_at cookie from a logged-in LinkedIn session
#
# Usage:
#   export TOFUCRAWL_API_URL=https://tofucrawl.yourdomain.com
#   export TOFUCRAWL_API_KEY=fc-tofu-your-secret
#   export LI_AT=your-li_at-cookie-value
#   ./deploy/examples/linkedin-scrape.sh "https://www.linkedin.com/in/someone/"

set -euo pipefail

URL="${1:?Usage: linkedin-scrape.sh <linkedin-url>}"
API_URL="${TOFUCRAWL_API_URL:?Set TOFUCRAWL_API_URL}"
API_KEY="${TOFUCRAWL_API_KEY:?Set TOFUCRAWL_API_KEY}"
LI_AT="${LI_AT:?Set LI_AT to your LinkedIn li_at cookie}"

COOKIE="li_at=${LI_AT}"
if [[ -n "${JSESSIONID:-}" ]]; then
  COOKIE="${COOKIE}; JSESSIONID=\"${JSESSIONID}\""
fi

curl -s "${API_URL}/v1/scrape" \
  -H "Authorization: Bearer ${API_KEY}" \
  -H "Content-Type: application/json" \
  -d "$(jq -n \
    --arg url "$URL" \
    --arg cookie "$COOKIE" \
    '{
      url: $url,
      formats: ["markdown"],
      onlyMainContent: true,
      waitFor: 5000,
      proxy: "stealth",
      headers: {
        Cookie: $cookie,
        "Accept-Language": "en-US,en;q=0.9"
      }
    }')" | jq .
