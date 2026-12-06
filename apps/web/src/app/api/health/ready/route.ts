import { getSupabaseConfig } from "@/server/supabase";

export const dynamic = "force-dynamic";

type ComponentState = "not_configured" | "not_checked" | "available" | "failure";

/** Readiness: critical dependencies with timeout; no URLs, versions or error text exposed. */
export async function GET(): Promise<Response> {
  const config = getSupabaseConfig();
  let database: ComponentState = "not_configured";
  if (config) {
    try {
      const res = await fetch(`${config.url}/auth/v1/health`, {
        headers: { apikey: config.publishableKey },
        signal: AbortSignal.timeout(2000),
        cache: "no-store",
      });
      database = res.ok ? "available" : "failure";
    } catch {
      database = "failure";
    }
  }
  const ready = database === "available";
  return Response.json(
    { status: ready ? "ready" : "not_ready", components: { auth: database } },
    { status: ready ? 200 : 503, headers: { "Cache-Control": "no-store" } },
  );
}
