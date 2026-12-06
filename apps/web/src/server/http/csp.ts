/**
 * Content Security Policy (SPEC §14). Scripts only from this origin with a per-request nonce
 * ('strict-dynamic' lets Next.js load its own chunks); no inline styles, plugins or framing.
 */
export function buildCsp(nonce: string, supabaseUrl?: string): string {
  const dev = process.env.NODE_ENV === "development";
  const supabase = supabaseUrl ? new URL(supabaseUrl).origin : "";
  return [
    "default-src 'self'",
    `script-src 'self' 'nonce-${nonce}' 'strict-dynamic'${dev ? " 'unsafe-eval'" : ""}`,
    `style-src 'self'${dev ? " 'unsafe-inline'" : ""}`,
    "img-src 'self' data:",
    "font-src 'self'",
    `connect-src 'self'${supabase ? ` ${supabase}` : ""}`,
    `form-action 'self'${supabase ? ` ${supabase}` : ""} https://accounts.google.com`,
    "frame-ancestors 'none'",
    "frame-src 'none'",
    "object-src 'none'",
    "base-uri 'self'",
    ...(dev ? [] : ["upgrade-insecure-requests"]),
  ].join("; ");
}

export function newNonce(): string {
  return Buffer.from(crypto.randomUUID()).toString("base64");
}
