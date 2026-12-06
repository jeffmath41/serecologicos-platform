export const dynamic = "force-dynamic";

/** Liveness: minimal process response, no dependency or configuration details. */
export function GET(): Response {
  return Response.json({ status: "ok" }, { headers: { "Cache-Control": "no-store" } });
}
