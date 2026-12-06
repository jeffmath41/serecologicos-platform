#!/usr/bin/env bash
# Run SQL test files for a suite (integration|security) against a freshly reset DEV DB.
set -euo pipefail
SUITE="${1:?suite required}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONTAINER="${SERECO_DB_CONTAINER:-sereco-dev-db}"
bash "$ROOT/scripts/db-reset.sh"
shopt -s nullglob
files=("$ROOT"/supabase/tests/"$SUITE"_*.sql)
if [ ${#files[@]} -eq 0 ]; then echo "NOT_RUN: no $SUITE tests yet"; exit 1; fi
for f in "${files[@]}"; do
  echo "run $(basename "$f")"
  docker exec -i "$CONTAINER" psql -v ON_ERROR_STOP=1 -q -U postgres -d sereco -f - < "$f"
done
echo "PASS: $SUITE"
