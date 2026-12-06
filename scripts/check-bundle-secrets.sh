#!/usr/bin/env bash
# T29: the client bundle (what browsers download) must not contain server secrets.
# Optional: FORBIDDEN_VALUES="v1 v2" adds exact values (e.g. the local secret key) to the search.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STATIC="$ROOT/apps/web/.next/static"
[ -d "$STATIC" ] || { echo "NOT_RUN: build first (pnpm build)"; exit 1; }
patterns=('sb_secret_' 'service_role' 'SUPABASE_SECRET_KEY' 'postgres://' 'postgresql://' 'BEGIN [A-Z ]*PRIVATE KEY' 'WORKER_DATABASE_URL')
fail=0
for p in "${patterns[@]}"; do
  if grep -rIlE -- "$p" "$STATIC" >/dev/null 2>&1; then echo "FAIL: pattern '$p' found in client bundle"; fail=1; fi
done
for v in ${FORBIDDEN_VALUES:-}; do
  if grep -rIlF -- "$v" "$STATIC" >/dev/null 2>&1; then echo "FAIL: a forbidden secret value is in the client bundle"; fail=1; fi
done
files=$(find "$STATIC" -type f | wc -l)
[ "$fail" -eq 0 ] && echo "PASS: no secrets in client bundle ($files files scanned)"
exit "$fail"
