import { ApiError } from "../http/errors";

/** Permission catalog (mirrors public.permissions). Unknown codes are a compile error. */
export const PERMISSIONS = [
  "organization.read",
  "organization.update",
  "organization.scope.all_projects",
  "user.read",
  "user.invite",
  "user.suspend",
  "role.assign",
  "role.assign_privileged",
  "project.read",
  "project.create",
  "project.update",
  "project.archive",
  "project.members.manage",
  "audit.read",
  "audit.export",
  "job.read",
  "job.retry",
  "job.cancel",
  "settings.read",
  "settings.update",
] as const;
export type Permission = (typeof PERMISSIONS)[number];

/** Minimal surface of the user-scoped Supabase client used for authorization. */
export interface AuthzClient {
  auth: { getUser(): Promise<{ data: { user: { id: string } | null }; error: unknown }> };
  rpc(fn: "check_permission", args: Record<string, unknown>): PromiseLike<{ data: unknown; error: unknown }>;
}

export interface RequestContext {
  userId: string;
  requestId: string;
  client: AuthzClient;
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Identity comes only from the validated session (getUser verifies with the Auth server). */
export async function resolveContext(client: AuthzClient | null, requestId: string): Promise<RequestContext> {
  if (!client) throw new ApiError("NOT_CONFIGURED");
  const { data, error } = await client.auth.getUser();
  if (error || !data.user) throw new ApiError("UNAUTHENTICATED");
  return { userId: data.user.id, requestId, client };
}

/**
 * Server-side authorization (SPEC §9). Active membership, organization status, role
 * permissions and project scope are evaluated in the database for the session user; the
 * client never supplies the actor. Project-scoped denials surface as 404 to avoid enumeration.
 */
export async function requirePermission(
  ctx: RequestContext,
  scope: { organizationId: string; projectId?: string },
  permission: Permission,
): Promise<void> {
  if (!UUID.test(scope.organizationId) || (scope.projectId !== undefined && !UUID.test(scope.projectId))) {
    throw new ApiError("VALIDATION_FAILED");
  }
  const { data, error } = await ctx.client.rpc("check_permission", {
    p_organization_id: scope.organizationId,
    p_permission: permission,
    p_project_id: scope.projectId ?? null,
  });
  if (error) throw new ApiError("INTERNAL_ERROR");
  if (data !== true) throw new ApiError(scope.projectId ? "NOT_FOUND" : "PERMISSION_DENIED");
}
