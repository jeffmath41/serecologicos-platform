/**
 * Job queue tests (T19–T24, T38) against the LOCAL Supabase Postgres, using a dedicated
 * DEV login that inherits the sereco_worker role (no human session, no service key).
 */
import { execFileSync } from "node:child_process";
import pg from "pg";
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest";
import { runOnce, type WorkerOptions } from "../../services/workers/src/worker.ts";

const DB = process.env.SUPABASE_LOCAL_DB_URL ?? "postgresql://postgres:postgres@127.0.0.1:54322/postgres";
const WORKER_DB = DB.replace("postgres:postgres@", "sereco_worker_dev:devonly-worker@");
const local = /127\.0\.0\.1|localhost/.test(DB);

let owner: pg.Pool;
let workerA: pg.Pool;
let workerB: pg.Pool;
let orgId = "";
const ADMIN = "f0000000-0000-0000-0000-000000000001";
const opts = (id: string, lease = 30): WorkerOptions => ({ workerId: id, leaseSeconds: lease, maxConcurrency: 1, pollMs: 10 });

/** Runs an RPC as the synthetic admin through RLS (role authenticated + JWT sub claim). */
async function asAdmin<T = { ok: boolean; data?: Record<string, unknown>; error?: { code: string } }>(sql: string, params: unknown[]): Promise<T> {
  const c = await owner.connect();
  try {
    await c.query("BEGIN");
    await c.query("SET LOCAL ROLE authenticated");
    await c.query("SELECT set_config('request.jwt.claim.sub', $1, true)", [ADMIN]);
    const r = await c.query(sql, params);
    await c.query("COMMIT");
    return Object.values(r.rows[0] ?? {})[0] as T;
  } catch (e) {
    await c.query("ROLLBACK");
    throw e;
  } finally {
    c.release();
  }
}

const enqueue = (type: string, payload: object = {}, max = 3, key: string | null = null) =>
  asAdmin("SELECT public.enqueue_job($1, $2, $3, $4, $5)", [orgId, type, payload, key, max]);
const job = async (id: string) => (await owner.query("SELECT * FROM public.jobs WHERE id = $1", [id])).rows[0];

describe.runIf(local)("persistent job queue", () => {
  beforeAll(async () => {
    execFileSync("pnpm", ["exec", "supabase", "db", "reset", "--local"], { stdio: "ignore" });
    owner = new pg.Pool({ connectionString: DB, max: 4 });
    await owner.query(`DO $$ BEGIN
      IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sereco_worker_dev') THEN
        CREATE ROLE sereco_worker_dev LOGIN PASSWORD 'devonly-worker' IN ROLE sereco_worker; END IF; END $$`);
    orgId = (await owner.query("SELECT (private.bootstrap_organization('admin.jobs@test.invalid')->>'organization_id') AS id")).rows[0].id;
    await owner.query("INSERT INTO auth.users (id, email, email_confirmed_at) VALUES ($1, 'jobs.admin@test.invalid', now())", [ADMIN]);
    await owner.query("INSERT INTO public.profiles (id, display_name, email) VALUES ($1, 'Admin', 'jobs.admin@test.invalid')", [ADMIN]);
    const m = await owner.query("INSERT INTO public.organization_memberships (organization_id, user_id, status, joined_at) VALUES ($1, $2, 'active', now()) RETURNING id", [orgId, ADMIN]);
    await owner.query("INSERT INTO public.membership_roles (organization_id, membership_id, role_id) SELECT $1, $2, id FROM public.roles WHERE code = 'ORG_ADMIN' AND organization_id IS NULL", [orgId, m.rows[0].id]);
    workerA = new pg.Pool({ connectionString: WORKER_DB, max: 3 });
    workerB = new pg.Pool({ connectionString: WORKER_DB, max: 3 });
  }, 120_000);

  afterAll(async () => {
    await Promise.all([owner?.end(), workerA?.end(), workerB?.end()]);
  });

  beforeEach(async () => {
    await owner.query("UPDATE public.jobs SET status = 'cancelled', lease_token = NULL, lease_expires_at = NULL, completed_at = now() WHERE status IN ('queued', 'running')");
  });

  it("T38: without a live worker, enqueue is refused (no job left waiting forever)", async () => {
    await owner.query("DELETE FROM public.worker_heartbeats");
    const r = await enqueue("system.health_check");
    expect(r.error?.code).toBe("WORKER_NOT_AVAILABLE");
    expect((await owner.query("SELECT count(*)::int AS n FROM public.jobs")).rows[0].n).toBe(0);
  });

  it("T24: invalid payloads and unknown types are rejected", async () => {
    await workerA.query("SELECT private.worker_heartbeat('worker-a')");
    expect((await enqueue("system.test_execution", { value: "DROP TABLE" })).error?.code).toBe("VALIDATION_FAILED");
    expect((await enqueue("system.test_execution", { value: 1, code: "process.exit()" })).error?.code).toBe("VALIDATION_FAILED");
    expect((await enqueue("system.shell", {})).error?.code).toBe("VALIDATION_FAILED");
  });

  it("T19: successful job completes and is audited; idempotency key deduplicates", async () => {
    const r = await enqueue("system.test_execution", { value: 21 }, 3, "idem-key-0001");
    const again = await enqueue("system.test_execution", { value: 21 }, 3, "idem-key-0001");
    expect(again.data?.deduplicated).toBe(true);
    expect(await runOnce(workerA, opts("worker-a"))).toBe("completed");
    const j = await job(String(r.data?.id));
    expect(j.result).toEqual({ echoed: 21, doubled: 42 });
    const actions = (await owner.query("SELECT action FROM public.audit_events WHERE resource_id = $1 ORDER BY created_at", [j.id])).rows.map((x) => x.action);
    expect(actions).toEqual(["JOB.CREATED", "JOB.STARTED", "JOB.COMPLETED"]);
  });

  it("T20: non-retryable failure is visible with its error code", async () => {
    const r = await enqueue("system.test_failure");
    expect(await runOnce(workerA, opts("worker-a"))).toBe("failed");
    expect((await job(String(r.data?.id))).error_code).toBe("TEST_FAILURE");
  });

  it("T21: retryable failure backs off, respects the limit, and can succeed", async () => {
    const r = await enqueue("system.test_retry", { succeed_on_attempt: 3 }, 3);
    const id = String(r.data?.id);
    expect(await runOnce(workerA, opts("worker-a"))).toBe("queued");
    const j1 = await job(id);
    expect(new Date(j1.available_at).getTime()).toBeGreaterThan(Date.now()); // backoff applied
    expect(await runOnce(workerA, opts("worker-a"))).toBeNull(); // not yet due
    await owner.query("UPDATE public.jobs SET available_at = now() WHERE id = $1", [id]);
    expect(await runOnce(workerA, opts("worker-a"))).toBe("queued");
    await owner.query("UPDATE public.jobs SET available_at = now() WHERE id = $1", [id]);
    expect(await runOnce(workerA, opts("worker-a"))).toBe("completed");
    expect((await owner.query("SELECT count(*)::int AS n FROM public.job_attempts WHERE job_id = $1", [id])).rows[0].n).toBe(3);

    const capped = await enqueue("system.test_retry", { succeed_on_attempt: 5 }, 2);
    expect(await runOnce(workerA, opts("worker-a"))).toBe("queued");
    await owner.query("UPDATE public.jobs SET available_at = now() WHERE id = $1", [capped.data?.id]);
    expect(await runOnce(workerA, opts("worker-a"))).toBe("failed");
  });

  it("T22: two workers racing for one job — exactly one claim", async () => {
    const r = await enqueue("system.health_check");
    const [a, b] = await Promise.all([
      workerA.query("SELECT private.claim_job('worker-a', 30) AS job"),
      workerB.query("SELECT private.claim_job('worker-b', 30) AS job"),
    ]);
    const claimed = [a.rows[0].job, b.rows[0].job].filter(Boolean);
    expect(claimed).toHaveLength(1);
    expect(claimed[0].id).toBe(r.data?.id);
  });

  it("T23: expired lease is recovered; the stale worker cannot overwrite the result", async () => {
    const r = await enqueue("system.test_execution", { value: 1 });
    const id = String(r.data?.id);
    const stale = (await workerA.query("SELECT private.claim_job('worker-a', 1) AS job")).rows[0].job;
    await new Promise((res) => setTimeout(res, 1300));
    const fresh = (await workerB.query("SELECT private.claim_job('worker-b', 30) AS job")).rows[0].job;
    expect(fresh.id).toBe(id);
    expect(fresh.attempt).toBe(2);
    const staleFinish = await workerA.query("SELECT private.finish_job($1, $2, 'completed', $3) AS s", [id, stale.lease_token, { echoed: 999 }]);
    expect(staleFinish.rows[0].s).toBe("lease_lost");
    const staleBeat = await workerA.query("SELECT private.heartbeat_job($1, $2) AS s", [id, stale.lease_token]);
    expect(staleBeat.rows[0].s).toBe("lease_lost");
    const ok = await workerB.query("SELECT private.finish_job($1, $2, 'completed', $3) AS s", [id, fresh.lease_token, { echoed: 1 }]);
    expect(ok.rows[0].s).toBe("completed");
    expect((await job(id)).result).toEqual({ echoed: 1 });
    const attempts = (await owner.query("SELECT attempt_number, status FROM public.job_attempts WHERE job_id = $1 ORDER BY attempt_number", [id])).rows;
    expect(attempts).toEqual([{ attempt_number: 1, status: "lease_expired" }, { attempt_number: 2, status: "completed" }]);
  });

  it("cancellation: queued is immediate, running is cooperative", async () => {
    const q = await enqueue("system.health_check");
    expect((await asAdmin("SELECT public.cancel_job($1, $2)", [q.data?.id, "cancelar en cola"])).data?.status).toBe("cancelled");
    const r = await enqueue("system.health_check");
    const claimed = (await workerA.query("SELECT private.claim_job('worker-a', 30) AS job")).rows[0].job;
    expect((await asAdmin("SELECT public.cancel_job($1, $2)", [r.data?.id, "cancelar en curso"])).data?.status).toBe("cancel_requested");
    expect((await job(String(r.data?.id))).status).toBe("running"); // not claimed as cancelled yet
    expect((await workerA.query("SELECT private.heartbeat_job($1, $2) AS s", [claimed.id, claimed.lease_token])).rows[0].s).toBe("cancel_requested");
    expect((await workerA.query("SELECT private.finish_job($1, $2, 'cancelled') AS s", [claimed.id, claimed.lease_token])).rows[0].s).toBe("cancelled");
  });

  it("worker role is least-privilege: no direct table access, no human RPCs", async () => {
    await expect(workerA.query("SELECT * FROM public.projects")).rejects.toThrow(/permission denied/);
    await expect(workerA.query("UPDATE public.jobs SET status = 'completed'")).rejects.toThrow(/permission denied/);
    await expect(workerA.query("SELECT private.bootstrap_organization('x@test.invalid')")).rejects.toThrow(/permission denied/);
  });
});
