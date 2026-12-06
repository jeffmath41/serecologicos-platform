#!/usr/bin/env bash
# Disaster-recovery drill on the LOCAL Supabase stack (DEV, synthetic data only).
# 1) create synthetic data, 2) logical backup of data (public + auth) with pg_dump,
# 3) rebuild an EMPTY database from versioned migrations, 4) restore data,
# 5) compare per-table row counts and audit checksum, verify RLS still isolates,
# 6) report measured times. Schema comes from migrations (Git); data from the dump.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DB="${SUPABASE_LOCAL_DB_URL:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}"
case "$DB" in *127.0.0.1*|*localhost*) ;; *) echo "refusing non-local database"; exit 2;; esac
CONTAINER=supabase_db_serecologicos-platform
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
q() { psql "$DB" -v ON_ERROR_STOP=1 -At -c "$1"; }
cd "$ROOT"

echo "== 1. synthetic data"
pnpm exec supabase db reset >/dev/null
q "SELECT private.bootstrap_organization('dr.admin@test.invalid')" > "$WORK/boot.json"
TOKEN=$(python3 -c "import json,sys;print(json.load(open('$WORK/boot.json'))['token'])")
q "INSERT INTO auth.users (id, instance_id, aud, role, email, email_confirmed_at, created_at, updated_at)
   VALUES ('d1000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'dr.admin@test.invalid', now(), now(), now())" >/dev/null
psql "$DB" -v ON_ERROR_STOP=1 -q <<SQL
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'd1000000-0000-0000-0000-000000000001', true) \g /dev/null
SELECT public.accept_invitation('$TOKEN') \g /dev/null
-- 25 projects: below the per-user creation limit (30/h, migration 0007).
SELECT public.create_project((SELECT id FROM public.organizations WHERE slug='serecologicos'), 'DR-'||g, 'Proyecto DR '||g, 'industrial_biotransformation') FROM generate_series(1,25) g \g /dev/null
SELECT public.update_project(id, version, '{"description":"dato sintético DR"}', 'prueba DR') FROM public.projects WHERE code = 'UBT-EL-TUNAL' \g /dev/null
COMMIT;
SQL

TABLES="auth.users public.organizations public.organization_settings public.profiles public.organization_memberships public.membership_roles public.projects public.project_phases public.project_members public.invitations public.audit_events public.security_events public.jobs public.job_attempts public.feature_flags"
counts() { for t in $TABLES; do echo "$t $(q "SELECT count(*) FROM $t")"; done; }
counts > "$WORK/before.txt"
q "SELECT md5(string_agg(id::text || action || created_at::text, ',' ORDER BY id)) FROM public.audit_events" > "$WORK/audit_before.txt"

echo "== 2. backup (data only; schema is versioned in Git)"
t0=$(date +%s.%N)
docker exec "$CONTAINER" pg_dump -U postgres -d postgres --data-only --no-owner \
  --table='public.*' --table=auth.users --table=auth.identities \
  --exclude-table-data="public.worker_heartbeats" > "$WORK/backup.sql"
t1=$(date +%s.%N)
sha256sum "$WORK/backup.sql" | cut -c1-16 > "$WORK/backup.sha"

echo "== 3. rebuild empty database from migrations"
pnpm exec supabase db reset --no-seed >/dev/null
# The reset re-seeds role/permission catalogs from migrations; remove them so the dump restores exact rows.
psql "$DB" -v ON_ERROR_STOP=1 -q -c "DELETE FROM public.role_permissions; DELETE FROM public.roles; DELETE FROM public.permissions;"
t2=$(date +%s.%N)

echo "== 4. restore data"
# Seed triggers (feature flags per organization) must not re-create rows the dump already holds.
PGOPTIONS='-c sereco.restoring=on' psql "$DB" -v ON_ERROR_STOP=1 -q -f "$WORK/backup.sql" >/dev/null 2>"$WORK/restore.err" || { cat "$WORK/restore.err"; exit 1; }
t3=$(date +%s.%N)

echo "== 5. verify"
counts > "$WORK/after.txt"
q "SELECT md5(string_agg(id::text || action || created_at::text, ',' ORDER BY id)) FROM public.audit_events" > "$WORK/audit_after.txt"
diff "$WORK/before.txt" "$WORK/after.txt" && echo "row counts: identical ($(wc -l < "$WORK/after.txt") tables)"
diff "$WORK/audit_before.txt" "$WORK/audit_after.txt" && echo "audit checksum: identical"
# RLS still enforced after restore: a non-member sees nothing, the restored admin sees all projects.
as_user() { printf "BEGIN;\nSET LOCAL ROLE authenticated;\nSELECT set_config('request.jwt.claim.sub','%s',true) \\g /dev/null\nSELECT count(*) FROM public.projects;\nROLLBACK;\n" "$1" | psql "$DB" -At -f - | grep -E '^[0-9]+$'; }
VISIBLE_ADMIN=$(as_user d1000000-0000-0000-0000-000000000001)
VISIBLE_OUTSIDER=$(as_user d9999999-0000-0000-0000-000000000009)
test "$VISIBLE_ADMIN" = "$(q 'SELECT count(*) FROM public.projects')" && test "$VISIBLE_OUTSIDER" = "0" && echo "RLS after restore: admin sees $VISIBLE_ADMIN, outsider sees 0"
q "SELECT relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r' AND NOT c.relrowsecurity" | { read -r x || true; test -z "${x:-}" && echo "RLS enabled on every public table"; }
python3 - "$t0" "$t1" "$t2" "$t3" "$(stat -c %s "$WORK/backup.sql")" <<'PY'
import sys
t0,t1,t2,t3,size=map(float,sys.argv[1:])
print(f"== 6. timings: backup {t1-t0:.1f}s · rebuild {t2-t1:.1f}s · restore {t3-t2:.1f}s · total restore path {t3-t1:.1f}s · dump {size/1024:.0f} KiB")
PY
echo "PASS: dr-drill"
