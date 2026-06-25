#!/usr/bin/env bash
# Sync bcharleson/tofucrawl with firecrawl/firecrawl upstream.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT}"

git remote add upstream https://github.com/firecrawl/firecrawl.git 2>/dev/null || true

echo "==> Fetching upstream..."
git fetch upstream

BRANCH="${1:-main}"
echo "==> Merging upstream/${BRANCH} into current branch..."
git merge "upstream/${BRANCH}" -m "chore: sync upstream firecrawl/${BRANCH}"

echo "==> Done. Review conflicts, then: git push origin HEAD"
