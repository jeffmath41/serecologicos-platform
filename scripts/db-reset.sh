#!/usr/bin/env bash
# DEV/TEST ONLY: recreate an isolated, disposable PostgreSQL 16 database in Docker and
# apply the Supabase shim plus every migration in order. Synthetic data only.
set -euo pipefail
CONTAINER="${SERECO_DB_CONTAINER:-sereco-dev-db}"
PORT="${SERECO_DB_PORT:-54329}"
IMAGE="postgres:16"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
docker run -d --name "$CONTAINER" -e POSTGRES_PASSWORD=devonly -e POSTGRES_DB=sereco \
  -p "127.0.0.1:${PORT}:5432" "$IMAGE" >/dev/null
for _ in $(seq 1 60); do
  docker exec "$CONTAINER" pg_isready -U postgres -d sereco >/dev/null 2>&1 && break
  sleep 1
done
sleep 1

run_sql() { docker exec -i "$CONTAINER" psql -v ON_ERROR_STOP=1 -q -U postgres -d sereco -f - < "$1"; }

run_sql "$ROOT/supabase/tests/00_supabase_shim.sql"
for f in "$ROOT"/supabase/migrations/*.sql; do
  echo "apply $(basename "$f")"
  run_sql "$f"
done
echo "DEV database ready (container $CONTAINER)"
