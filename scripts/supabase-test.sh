#!/usr/bin/env bash
# Run the SQL suites against the LOCAL Supabase stack (supabase start), after a db reset.
# DEV only: uses the local, well-known development connection string.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DB_URL="${SUPABASE_LOCAL_DB_URL:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}"
case "$DB_URL" in *127.0.0.1*|*localhost*) ;; *) echo "refusing non-local database"; exit 2;; esac
(cd "$ROOT" && pnpm exec supabase db reset --local >/dev/null)
for f in "$ROOT"/supabase/tests/integration_*.sql "$ROOT"/supabase/tests/security_*.sql; do
  echo "run $(basename "$f")"
  psql "$DB_URL" -v ON_ERROR_STOP=1 -q -f "$f" >/dev/null
done
echo "PASS: supabase-local"
