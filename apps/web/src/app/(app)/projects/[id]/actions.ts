"use server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { z } from "zod";
import { requireSession } from "@/server/session";

const schema = z.object({
  id: z.uuid(),
  version: z.coerce.number().int().positive(),
  name: z.string().trim().min(1).max(200),
  description: z.string().trim().max(5000),
  location: z.string().trim().max(300),
  reason: z.string().trim().min(5, "Indica el motivo del cambio").max(1000),
});

export interface UpdateState {
  error?: string;
  ok?: boolean;
}

const MESSAGES: Record<string, string> = {
  VERSION_CONFLICT: "Otra persona modificó el proyecto. Recarga la página para ver la versión actual.",
  PROJECT_ACCESS_DENIED: "No tienes permiso para editar este proyecto.",
  NOT_FOUND: "El proyecto no existe o no está disponible.",
  PROJECT_ARCHIVED: "El proyecto está archivado.",
  VALIDATION_FAILED: "Los datos no son válidos.",
};

/** Only allow-listed fields are sent; actor and timestamps are set by the database. */
export async function updateProjectAction(_prev: UpdateState, formData: FormData): Promise<UpdateState> {
  const parsed = schema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) return { error: parsed.error.issues[0]?.message ?? "Datos no válidos." };
  const { client } = await requireSession();
  const { id, version, reason, ...fields } = parsed.data;
  const changes = { name: fields.name, description: fields.description || null, location: fields.location || null };
  const { data, error } = await client.rpc("update_project", {
    p_project_id: id, p_expected_version: version, p_changes: changes, p_reason: reason, p_request_id: crypto.randomUUID(),
  });
  if (error) return { error: "No fue posible guardar el cambio." };
  if (!data?.ok) {
    const code = data?.error?.code as string | undefined;
    if (code === "UNAUTHENTICATED") redirect("/login");
    return { error: (code && MESSAGES[code]) ?? "No fue posible guardar el cambio." };
  }
  revalidatePath(`/projects/${id}`);
  return { ok: true };
}
