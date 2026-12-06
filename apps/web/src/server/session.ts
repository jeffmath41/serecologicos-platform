import "server-only";
import type { SupabaseClient, User } from "@supabase/supabase-js";
import { redirect } from "next/navigation";
import { createUserClient, getSupabaseConfig } from "./supabase";

export interface Session {
  client: SupabaseClient;
  user: User;
}

/** Validated session for Server Components/Actions; redirects to /login otherwise. */
export async function requireSession(): Promise<Session> {
  const client = await createUserClient();
  if (!client) redirect("/login?error=not_configured");
  const { data, error } = await client.auth.getUser();
  if (error || !data.user) redirect("/login");
  return { client, user: data.user };
}

/** Same-origin relative path only (prevents open redirects, T34). */
export function safeNextPath(value: string | null | undefined): string {
  if (!value || !value.startsWith("/") || value.startsWith("//") || value.includes("\\")) return "/dashboard";
  return value;
}

/** DEV-only synthetic password login: requires APP_ENV=development AND a loopback Supabase URL. */
export function devLoginEnabled(env: Record<string, string | undefined> = process.env): boolean {
  const cfg = getSupabaseConfig(env);
  return env.APP_ENV === "development" && !!cfg && /^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(cfg.url);
}
