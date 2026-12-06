"use server";
import { revalidatePath } from "next/cache";
import { z } from "zod";
import { rpcState, type ActionState } from "@/server/actions/result";
import { requireSession } from "@/server/session";

const reason = z.string().trim().min(5, "Indica el motivo (mínimo 5 caracteres).").max(1000);
const fail = (e: z.ZodError): ActionState => ({ error: e.issues[0]?.message ?? "Datos no válidos." });

export async function createProjectAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({
    organization_id: z.uuid(),
    code: z.string().trim().toUpperCase().regex(/^[A-Z0-9]+(-[A-Z0-9]+)*$/, "Código: letras, números y guiones.").max(40),
    name: z.string().trim().min(1).max(200),
    project_type: z.string().trim().regex(/^[a-z_]{1,60}$/, "Tipo: minúsculas y guion bajo."),
    location: z.string().trim().max(300),
  }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { client } = await requireSession();
  const d = parsed.data;
  const { data, error } = await client.rpc("create_project", {
    p_organization_id: d.organization_id, p_code: d.code, p_name: d.name, p_project_type: d.project_type,
    p_location: d.location || null, p_request_id: crypto.randomUUID(),
  });
  revalidatePath("/projects");
  return rpcState(data, error, "Proyecto creado y registrado en auditoría. Asigna miembros para darles acceso.");
}

export async function changeStatusAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({ id: z.uuid(), version: z.coerce.number().int().positive(), status: z.string(), reason }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { client } = await requireSession();
  const d = parsed.data;
  const { data, error } = await client.rpc("change_project_status", {
    p_project_id: d.id, p_expected_version: d.version, p_new_status: d.status, p_reason: d.reason, p_request_id: crypto.randomUUID(),
  });
  revalidatePath(`/projects/${d.id}`);
  return rpcState(data, error, "Estado actualizado y auditado.");
}

export async function archiveProjectAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({ id: z.uuid(), version: z.coerce.number().int().positive(), reason, confirm: z.literal("ARCHIVAR", { error: "Escribe ARCHIVAR para confirmar." }) }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { client } = await requireSession();
  const d = parsed.data;
  const { data, error } = await client.rpc("archive_project", { p_project_id: d.id, p_expected_version: d.version, p_reason: d.reason, p_request_id: crypto.randomUUID() });
  revalidatePath(`/projects/${d.id}`);
  return rpcState(data, error, "Proyecto archivado. El historial se conserva.");
}

export async function setMemberAction(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({ id: z.uuid(), membership_id: z.uuid(), active: z.enum(["true", "false"]) }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return fail(parsed.error);
  const { client } = await requireSession();
  const d = parsed.data;
  const { data, error } = await client.rpc("set_project_member", {
    p_project_id: d.id, p_membership_id: d.membership_id, p_active: d.active === "true", p_request_id: crypto.randomUUID(),
  });
  revalidatePath(`/projects/${d.id}`);
  return rpcState(data, error, d.active === "true" ? "Miembro asignado." : "Miembro retirado.");
}
