import { notFound } from "next/navigation";

export type FeatureKey = "project_management_basic" | "user_management" | "audit_engine";

interface FlagClient {
  from(table: "feature_flags"): {
    select(cols: "enabled"): {
      eq(c: "organization_id", v: string): { eq(c: "key", v: string): { maybeSingle(): PromiseLike<{ data: { enabled: boolean } | null }> } };
    };
  };
}

/** True only when the flag row exists and is enabled (deny by default). Never replaces RBAC. */
export async function featureEnabled(client: unknown, organizationId: string, key: FeatureKey): Promise<boolean> {
  const { data } = await (client as FlagClient).from("feature_flags").select("enabled").eq("organization_id", organizationId).eq("key", key).maybeSingle();
  return data?.enabled === true;
}

/** Server-side gate for pages: a disabled module is not reachable, not even by direct URL. */
export async function requireFeature(client: unknown, organizationId: string, key: FeatureKey): Promise<void> {
  if (!(await featureEnabled(client, organizationId, key))) notFound();
}
