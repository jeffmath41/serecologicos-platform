import { execFileSync } from "node:child_process";
import { writeFileSync } from "node:fs";
import { createClient } from "@supabase/supabase-js";

const API = "http://127.0.0.1:54321";
const DB = "postgresql://postgres:postgres@127.0.0.1:54322/postgres";
export const PASSWORD = "dev-only-Synthetic-1!";

/** Fresh local DB, corporate bootstrap and synthetic users (DEV only). */
export default async function globalSetup(): Promise<void> {
  execFileSync("pnpm", ["exec", "supabase", "db", "reset", "--local"], { stdio: "ignore" });
  const env = Object.fromEntries(
    execFileSync("pnpm", ["exec", "supabase", "status", "-o", "env"], { encoding: "utf8" })
      .split("\n").filter((l) => l.includes("="))
      .map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1).replace(/^"|"$/g, "")]),
  );
  const admin = createClient(API, env.SECRET_KEY ?? "", { auth: { persistSession: false } });
  const boot = JSON.parse(execFileSync("psql", [DB, "-At", "-c", "SELECT private.bootstrap_organization('admin.e2e@test.invalid')"], { encoding: "utf8" }));
  for (const email of ["admin.e2e@test.invalid", "outsider.e2e@test.invalid"]) {
    const { error } = await admin.auth.admin.createUser({ email, password: PASSWORD, email_confirm: true });
    if (error) throw error;
  }
  const user = createClient(API, env.PUBLISHABLE_KEY ?? "", { auth: { persistSession: false } });
  await user.auth.signInWithPassword({ email: "admin.e2e@test.invalid", password: PASSWORD });
  const { data } = await user.rpc("accept_invitation", { p_token: boot.token });
  if (!data?.ok) throw new Error("bootstrap invitation not accepted");
  const ubt = execFileSync("psql", [DB, "-At", "-c", "SELECT id FROM public.projects WHERE code = 'UBT-EL-TUNAL'"], { encoding: "utf8" }).trim();
  writeFileSync("tests/e2e/.state.json", JSON.stringify({ ubt }));
}
