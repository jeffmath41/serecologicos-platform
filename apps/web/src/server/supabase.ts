import "server-only";
import { createServerClient } from "@supabase/ssr";
import type { SupabaseClient } from "@supabase/supabase-js";
import { cookies } from "next/headers";

export interface SupabasePublicConfig {
  url: string;
  publishableKey: string;
}

/** Returns null when Supabase is not configured for this environment ("no configurado"). */
export function getSupabaseConfig(env: Record<string, string | undefined> = process.env): SupabasePublicConfig | null {
  const url = env.NEXT_PUBLIC_SUPABASE_URL;
  const publishableKey = env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;
  if (!url || !publishableKey) return null;
  if (!/^https:\/\//.test(url) && env.APP_ENV !== "development" && env.APP_ENV !== "test") return null;
  return { url, publishableKey };
}

/**
 * Per-request client acting AS THE USER (publishable key + session cookies), so RLS applies.
 * The secret/service key is never used for human requests.
 */
export async function createUserClient(): Promise<SupabaseClient | null> {
  const config = getSupabaseConfig();
  if (!config) return null;
  const cookieStore = await cookies();
  return createServerClient(config.url, config.publishableKey, {
    cookies: {
      getAll: () => cookieStore.getAll(),
      setAll: (toSet) => {
        try {
          for (const { name, value, options } of toSet) cookieStore.set(name, value, options);
        } catch {
          // Called from a Server Component: cookies are read-only there; middleware refreshes them.
        }
      },
    },
  });
}
