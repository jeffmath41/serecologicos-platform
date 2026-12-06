"use server";
import { revalidatePath } from "next/cache";
import { z } from "zod";
import { rpcState, type ActionState } from "@/server/actions/result";
import { requireSession } from "@/server/session";

const ROLES = ["ORG_ADMIN", "CHIEF_ARCHITECT", "EXECUTIVE", "PROJECT_MANAGER", "ENGINEER", "FINANCE", "PROCUREMENT", "OPERATOR", "AUDITOR", "VIEWER"] as const;
const reason = z.string().trim().min(5, "Indica el motivo (mínimo 5 caracteres).").max(1000);
const fail = (e: z.ZodError): ActionState => ({ error: e.issues[0]?.message ?? "Datos no válidos." });

export async function inviteAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({ organization_id: z.uuid(), email: z.email().max(200), role: z.enum(ROLES) }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { client } = await requireSession();
  const { data, error } = await client.rpc("create_invitation", {
    p_organization_id: parsed.data.organization_id, p_email: parsed.data.email, p_role_code: parsed.data.role, p_request_id: crypto.randomUUID(),
  });
  revalidatePath("/settings/users");
  const state = rpcState(data, error, "Invitación creada (válida 72 horas).");
  if (state.ok) state.secret = (data as { data: { token: string } }).data.token;
  return state;
}

export async function membershipStatusAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({ membership_id: z.uuid(), status: z.enum(["active", "suspended", "revoked"]), reason }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { client } = await requireSession();
  const { data, error } = await client.rpc("set_membership_status", {
    p_membership_id: parsed.data.membership_id, p_status: parsed.data.status, p_reason: parsed.data.reason, p_request_id: crypto.randomUUID(),
  });
  revalidatePath("/settings/users");
  return rpcState(data, error, "Estado actualizado y auditado.");
}

export async function roleAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({ membership_id: z.uuid(), role: z.enum(ROLES), grant: z.enum(["true", "false"]), reason }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { client } = await requireSession();
  const { data, error } = await client.rpc("set_membership_role", {
    p_membership_id: parsed.data.membership_id, p_role_code: parsed.data.role, p_grant: parsed.data.grant === "true", p_reason: parsed.data.reason, p_request_id: crypto.randomUUID(),
  });
  revalidatePath("/settings/users");
  return rpcState(data, error, parsed.data.grant === "true" ? "Rol asignado y auditado." : "Rol retirado y auditado.");
}
