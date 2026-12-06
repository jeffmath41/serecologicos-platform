import { resolveContext, type AuthzClient } from "@/server/auth/permissions";
import { ApiError } from "@/server/http/errors";
import { withApi } from "@/server/http/handler";
import { createUserClient } from "@/server/supabase";

export const dynamic = "force-dynamic";

/** Current user, memberships and roles — read through RLS as the session user. */
export const GET = withApi(async (requestId) => {
  const client = await createUserClient();
  const ctx = await resolveContext(client as unknown as AuthzClient | null, requestId);
  const supabase = client!;
  const [profile, memberships] = await Promise.all([
    supabase.from("profiles").select("id, display_name, email, preferred_language").eq("id", ctx.userId).maybeSingle(),
    supabase
      .from("organization_memberships")
      .select("id, organization_id, status, membership_roles(roles(code, name))")
      .eq("user_id", ctx.userId),
  ]);
  if (profile.error || memberships.error) throw new ApiError("INTERNAL_ERROR");
  return Response.json({ data: { user_id: ctx.userId, profile: profile.data, memberships: memberships.data } });
});
