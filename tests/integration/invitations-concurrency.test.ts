/**
 * T05: an invitation token accepted concurrently or reused yields exactly one membership.
 * Runs against the LOCAL Supabase Postgres with two independent connections.
 */
import { execFileSync } from "node:child_process";
import pg from "pg";
import { afterAll, beforeAll, describe, expect, it } from "vitest";

const DB = process.env.SUPABASE_LOCAL_DB_URL ?? "postgresql://postgres:postgres@127.0.0.1:54322/postgres";
const local = /127\.0\.0\.1|localhost/.test(DB);
const INVITEE = "c0000000-0000-0000-0000-000000000005";
const OTHER = "c0000000-0000-0000-0000-000000000006";

let pool: pg.Pool;
let token = "";
let orgId = "";

async function accept(userId: string, delayMs = 0): Promise<{ ok: boolean; error?: { code: string } }> {
  const c = await pool.connect();
  try {
    await c.query("BEGIN");
    await c.query("SET LOCAL ROLE authenticated");
    await c.query("SELECT set_config('request.jwt.claim.sub', $1, true)", [userId]);
    const r = await c.query("SELECT public.accept_invitation($1) AS r", [token]);
    if (delayMs) await c.query("SELECT pg_sleep($1)", [delayMs / 1000]);
    await c.query("COMMIT");
    return r.rows[0].r;
  } catch (e) {
    await c.query("ROLLBACK");
    throw e;
  } finally {
    c.release();
  }
}

describe.runIf(local)("T05 invitation acceptance under concurrency", () => {
  beforeAll(async () => {
    execFileSync("pnpm", ["exec", "supabase", "db", "reset", "--local"], { stdio: "ignore" });
    pool = new pg.Pool({ connectionString: DB, max: 6 });
    const boot = (await pool.query("SELECT private.bootstrap_organization('invitee@test.invalid') AS r")).rows[0].r;
    orgId = boot.organization_id;
    token = boot.token;
    await pool.query(
      "INSERT INTO auth.users (id, email, email_confirmed_at) VALUES ($1, 'invitee@test.invalid', now()), ($2, 'other@test.invalid', now())",
      [INVITEE, OTHER],
    );
  }, 120_000);

  afterAll(async () => {
    await pool?.end();
  });

  it("only one of two simultaneous acceptances succeeds", async () => {
    expect(token).toMatch(/^[0-9a-f]{64}$/);
    // The first transaction holds the invitation row lock for a moment; the second waits, then sees it consumed.
    const [a, b] = await Promise.all([accept(INVITEE, 300), accept(INVITEE)]);
    const oks = [a, b].filter((r) => r.ok);
    expect(oks).toHaveLength(1);
    const failed = [a, b].find((r) => !r.ok);
    expect(failed?.error?.code).toBe("INVITATION_INVALID");
    const m = await pool.query("SELECT count(*)::int AS n FROM public.organization_memberships WHERE organization_id = $1 AND user_id = $2", [orgId, INVITEE]);
    expect(m.rows[0].n).toBe(1);
    const roles = await pool.query("SELECT count(*)::int AS n FROM public.membership_roles mr JOIN public.organization_memberships m ON m.id = mr.membership_id WHERE m.user_id = $1", [INVITEE]);
    expect(roles.rows[0].n).toBe(1);
    const audit = await pool.query("SELECT count(*)::int AS n FROM public.audit_events WHERE organization_id = $1 AND action = 'USER.ACTIVATED'", [orgId]);
    expect(audit.rows[0].n).toBe(1);
  });

  it("a consumed token cannot be reused by anyone", async () => {
    expect((await accept(INVITEE)).error?.code).toBe("INVITATION_INVALID");
    expect((await accept(OTHER)).error?.code).toBe("INVITATION_INVALID");
    const m = await pool.query("SELECT count(*)::int AS n FROM public.organization_memberships WHERE user_id = $1", [OTHER]);
    expect(m.rows[0].n).toBe(0);
  });
});
