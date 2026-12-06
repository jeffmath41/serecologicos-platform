"use server";
import { headers } from "next/headers";
import { redirect } from "next/navigation";
import { z } from "zod";
import { devLoginEnabled, safeNextPath } from "@/server/session";
import { createUserClient } from "@/server/supabase";

export async function signInWithGoogle(formData: FormData): Promise<void> {
  const client = await createUserClient();
  if (!client) redirect("/login?error=not_configured");
  const origin = process.env.NEXT_PUBLIC_APP_URL || `${(await headers()).get("x-forwarded-proto") ?? "http"}://${(await headers()).get("host")}`;
  const next = safeNextPath(String(formData.get("next") ?? ""));
  // Identity only: no Drive or other Google scopes in phase 01.
  const { data, error } = await client.auth.signInWithOAuth({
    provider: "google",
    options: { redirectTo: `${origin}/auth/callback?next=${encodeURIComponent(next)}` },
  });
  if (error || !data.url) redirect("/login?error=oauth_unavailable");
  redirect(data.url);
}

const devSchema = z.object({ email: z.email().max(200), password: z.string().min(8).max(200) });

export async function devSignIn(formData: FormData): Promise<void> {
  if (!devLoginEnabled()) redirect("/login?error=disabled");
  const parsed = devSchema.safeParse({ email: formData.get("email"), password: formData.get("password") });
  if (!parsed.success) redirect("/login?error=invalid");
  const client = await createUserClient();
  if (!client) redirect("/login?error=not_configured");
  const { error } = await client.auth.signInWithPassword(parsed.data);
  // Same message for unknown user and wrong password (no enumeration).
  if (error) redirect("/login?error=denied");
  redirect(safeNextPath(String(formData.get("next") ?? "")));
}

export async function signOut(): Promise<void> {
  const client = await createUserClient();
  await client?.auth.signOut();
  redirect("/login");
}
