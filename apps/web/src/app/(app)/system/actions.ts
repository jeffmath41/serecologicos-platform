"use server";
import { revalidatePath } from "next/cache";
import { z } from "zod";
import { rpcState, type ActionState } from "@/server/actions/result";
import { requireSession } from "@/server/session";

export async function enqueueHealthCheck(_p: ActionState, fd: FormData): Promise<ActionState> {
  const parsed = z.object({ organization_id: z.uuid() }).safeParse(Object.fromEntries(fd));
  if (!parsed.success) return { error: "Datos no válidos." };
  const { client } = await requireSession();
  const { data, error } = await client.rpc("enqueue_job", {
    p_organization_id: parsed.data.organization_id, p_job_type: "system.health_check", p_payload: {}, p_request_id: crypto.randomUUID(),
  });
  revalidatePath("/system");
  if ((data as { error?: { code?: string } } | null)?.error?.code === "WORKER_NOT_AVAILABLE") return { error: "Worker no habilitado: no se encola el trabajo." };
  return rpcState(data, error, "Comprobación encolada.");
}
