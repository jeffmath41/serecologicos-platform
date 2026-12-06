/**
 * First vertical slice against the LOCAL Supabase stack (Auth + PostgREST + Postgres + RLS).
 * Synthetic identities only. Not a substitute for corporate Google OAuth validation (T01/T34).
 * Requires `pnpm exec supabase start`. Resets the LOCAL database at the start of the run.
 */
import { execFileSync } from "node:child_process";
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { beforeAll, describe, expect, it } from "vitest";

const API = process.env.SUPABASE_LOCAL_API_URL ?? "http://127.0.0.1:54321";
const DB = process.env.SUPABASE_LOCAL_DB_URL ?? "postgresql://postgres:postgres@127.0.0.1:54322/postgres";
const local = (u: string) => /127\.0\.0\.1|localhost/.test(u);

function statusEnv(): Record<string, string> {
  const out = execFileSync("pnpm", ["exec", "supabase", "status", "-o", "env"], { encoding: "utf8" });
  return Object.fromEntries(
    out.split("\n").filter((l) => l.includes("=")).map((l) => {
      const i = l.indexOf("=");
      return [l.slice(0, i), l.slice(i + 1).replace(/^"|"$/g, "")];
    }),
  );
}

function sql(query: string): string {
  return execFileSync("psql", [DB, "-At", "-v", "ON_ERROR_STOP=1", "-c", query], { encoding: "utf8" }).trim();
}

const PASSWORD = "dev-only-Synthetic-1!";
let publishable = "";
let adminApi: SupabaseClient;

async function signIn(email: string): Promise<SupabaseClient> {
  const c = createClient(API, publishable, { auth: { persistSession: false, autoRefreshToken: false } });
  const { error } = await c.auth.signInWithPassword({ email, password: PASSWORD });
  if (error) throw error;
  return c;
}

async function createUser(email: string): Promise<string> {
  const { data, error } = await adminApi.auth.admin.createUser({ email, password: PASSWORD, email_confirm: true });
  if (error) throw error;
  return data.user.id;
}

describe.runIf(local(API) && local(DB))("vertical slice on local Supabase", () => {
  let orgId = "";
  let ubtId = "";
  let admin: SupabaseClient;
  let pm: SupabaseClient;
  let pmMembership = "";

  beforeAll(async () => {
    const env = statusEnv();
    publishable = env.PUBLISHABLE_KEY ?? env.ANON_KEY ?? "";
    // Test-harness only: the secret key creates synthetic users. Never used for human requests.
    adminApi = createClient(API, env.SECRET_KEY ?? env.SERVICE_ROLE_KEY ?? "", { auth: { persistSession: false } });
    // Fresh local database for every run (audit tables are append-only, so no truncation).
    execFileSync("pnpm", ["exec", "supabase", "db", "reset", "--local"], { stdio: "ignore" });
    const boot = JSON.parse(sql("SELECT private.bootstrap_organization('admin.dev@test.invalid')"));
    orgId = boot.organization_id;
    await createUser("admin.dev@test.invalid");
    admin = await signIn("admin.dev@test.invalid");
    const accepted = await admin.rpc("accept_invitation", { p_token: boot.token });
    expect(accepted.data.ok).toBe(true);
    ubtId = sql("SELECT id FROM public.projects WHERE code = 'UBT-EL-TUNAL'");
  }, 120_000);

  it("T02: authenticated identity without invitation sees nothing and cannot write", async () => {
    await createUser("outsider.dev@test.invalid");
    const outsider = await signIn("outsider.dev@test.invalid");
    const projects = await outsider.from("projects").select("id");
    expect(projects.data).toEqual([]);
    const upd = await outsider.rpc("update_project", { p_project_id: ubtId, p_expected_version: 1, p_changes: { name: "x" } });
    expect(upd.data.error.code).toBe("NOT_FOUND");
  });

  it("admin sees UBT as draft with unknown data left empty", async () => {
    const { data } = await admin.from("projects").select("code, lifecycle_status, planned_start_date, manager_user_id, project_phases(status)").eq("id", ubtId).single();
    expect(data?.lifecycle_status).toBe("draft");
    expect(data?.planned_start_date).toBeNull();
    expect(data?.manager_user_id).toBeNull();
    expect(new Set((data?.project_phases as { status: string }[]).map((p) => p.status))).toEqual(new Set(["proposed_unvalidated"]));
  });

  it("invite → accept → assign → permitted edit persists with audit in the same transaction", async () => {
    const inv = await admin.rpc("create_invitation", { p_organization_id: orgId, p_email: "pm.dev@test.invalid", p_role_code: "PROJECT_MANAGER" });
    expect(inv.data.ok).toBe(true);
    await createUser("pm.dev@test.invalid");
    pm = await signIn("pm.dev@test.invalid");
    const acc = await pm.rpc("accept_invitation", { p_token: inv.data.data.token });
    expect(acc.data.ok).toBe(true);
    pmMembership = acc.data.data.membership_id;

    expect((await pm.from("projects").select("id")).data).toEqual([]); // T10 until assigned
    const add = await admin.rpc("set_project_member", { p_project_id: ubtId, p_membership_id: pmMembership, p_active: true, p_reason: "asignación DEV" });
    expect(add.data.ok).toBe(true);

    const upd = await pm.rpc("update_project", { p_project_id: ubtId, p_expected_version: 1, p_changes: { description: "Descripción sintética DEV" }, p_reason: "prueba vertical" });
    expect(upd.data).toMatchObject({ ok: true, data: { version: 2 } });
    const stale = await pm.rpc("update_project", { p_project_id: ubtId, p_expected_version: 1, p_changes: { description: "x" } });
    expect(stale.data.error.code).toBe("VERSION_CONFLICT"); // T33

    const events = await admin.from("audit_events").select("action, actor_id, before_data, after_data, reason").eq("project_id", ubtId).eq("action", "PROJECT.UPDATED");
    expect(events.data).toHaveLength(1);
    const pmUser = (await pm.auth.getUser()).data.user!.id;
    expect(events.data![0]).toMatchObject({ actor_id: pmUser, reason: "prueba vertical" });
    expect(events.data![0]!.after_data.description).toBe("Descripción sintética DEV");
  });

  it("T14/T16: direct REST writes are rejected by grants/RLS", async () => {
    const direct = await pm.from("projects").update({ name: "directo" }).eq("id", ubtId).select();
    expect(direct.error).not.toBeNull();
    const fake = await pm.from("audit_events").insert({ organization_id: orgId, actor_type: "user", action: "PROJECT.CREATED", resource_type: "project" });
    expect(fake.error).not.toBeNull();
    const del = await admin.from("audit_events").delete().eq("organization_id", orgId).select();
    expect(del.error).not.toBeNull();
  });

  it("T03: suspension cuts access even with the previous token still valid", async () => {
    const s = await admin.rpc("set_membership_status", { p_membership_id: pmMembership, p_status: "suspended", p_reason: "prueba de suspensión" });
    expect(s.data.ok).toBe(true);
    expect((await pm.from("projects").select("id")).data).toEqual([]);
    const upd = await pm.rpc("update_project", { p_project_id: ubtId, p_expected_version: 2, p_changes: { description: "y" } });
    expect(upd.data.error.code).toBe("NOT_FOUND");
  });

  it("T13: requests without a session are denied", async () => {
    const anon = createClient(API, publishable, { auth: { persistSession: false } });
    const r = await anon.rpc("update_project", { p_project_id: ubtId, p_expected_version: 2, p_changes: { name: "x" } });
    expect(r.error).not.toBeNull();
    const p = await anon.from("projects").select("id");
    expect(p.error ?? p.data?.length === 0).toBeTruthy();
  });
});
