"use server";
import { revalidatePath } from "next/cache";
import { z } from "zod";
import { rpcState, type ActionState } from "@/server/actions/result";
import { requireSession } from "@/server/session";

const reason = z.string().trim().min(5, "Indica el motivo (mínimo 5 caracteres).").max(1000);
const fail = (e: z.ZodError): ActionState => ({ error: e.issues[0]?.message ?? "Datos no válidos." });

export async function updateOrganizationAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({
    organization_id: z.uuid(),
    version: z.coerce.number().int().positive(),
    name: z.string().trim().min(1, "El nombre es obligatorio.").max(200),
    legal_name: z.string().trim().max(300),
    tax_id: z.string().trim().max(50),
    timezone: z.string().trim().min(1).max(64),
    reason,
  }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { organization_id, version, reason: why, ...changes } = parsed.data;
  const { client } = await requireSession();
  const { data, error } = await client.rpc("update_organization", {
    p_organization_id: organization_id, p_expected_version: version, p_changes: changes, p_reason: why, p_request_id: crypto.randomUUID(),
  });
  revalidatePath("/settings/organization");
  return rpcState(data, error, "Organización actualizada y auditada.");
}

export async function featureFlagAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({
    organization_id: z.uuid(),
    key: z.enum(["project_management_basic", "user_management", "audit_engine"]),
    enabled: z.enum(["true", "false"]),
    reason,
  }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { client } = await requireSession();
  const { data, error } = await client.rpc("set_feature_flag", {
    p_organization_id: parsed.data.organization_id, p_key: parsed.data.key, p_enabled: parsed.data.enabled === "true",
    p_reason: parsed.data.reason, p_request_id: crypto.randomUUID(),
  });
  revalidatePath("/settings/organization");
  return rpcState(data, error, "Módulo actualizado y auditado.");
}
