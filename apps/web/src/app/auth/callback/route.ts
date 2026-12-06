import { NextResponse } from "next/server";
import { safeNextPath } from "@/server/session";
import { createUserClient } from "@/server/supabase";

export const dynamic = "force-dynamic";

/** OAuth callback (PKCE code exchange). Redirect target is restricted to same-origin paths. */
export async function GET(request: Request): Promise<Response> {
  const url = new URL(request.url);
  const code = url.searchParams.get("code");
  const next = safeNextPath(url.searchParams.get("next"));
  const client = await createUserClient();
  if (!code || !client) return NextResponse.redirect(new URL("/login?error=callback", url.origin));
  const { error } = await client.auth.exchangeCodeForSession(code);
  if (error) return NextResponse.redirect(new URL("/login?error=callback", url.origin));
  return NextResponse.redirect(new URL(next, url.origin));
}
