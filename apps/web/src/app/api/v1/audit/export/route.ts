import { z } from "zod";
import { toCsv } from "@/server/audit/csv";
import { resolveContext, type AuthzClient } from "@/server/auth/permissions";
import { ApiError, fromRpcCode } from "@/server/http/errors";
import { withApi } from "@/server/http/handler";
import { featureEnabled } from "@/server/features";
import { createUserClient } from "@/server/supabase";

export const dynamic = "force-dynamic";

const query = z.object({
  organization_id: z.uuid(),
  project_id: z.uuid().optional(),
  from: z.iso.datetime({ offset: true }),
  to: z.iso.datetime({ offset: true }),
});

const COLUMNS = ["created_at", "action", "actor_type", "actor_id", "project_id", "resource_type", "resource_id", "reason", "correlation_id"] as const;

/** Authorized CSV export. Permission check, row selection and the export audit event happen in one DB transaction. */
export const GET = withApi(async (requestId, request) => {
  const client = await createUserClient();
  await resolveContext(client as unknown as AuthzClient | null, requestId);
  const parsed = query.safeParse(Object.fromEntries(new URL(request.url).searchParams));
  if (!parsed.success) throw new ApiError("VALIDATION_FAILED");
  if (!(await featureEnabled(client, parsed.data.organization_id, "audit_engine"))) throw new ApiError("NOT_FOUND");
  const { data, error } = await client!.rpc("export_audit_events", {
    p_organization_id: parsed.data.organization_id,
    p_project_id: parsed.data.project_id ?? null,
    p_from: parsed.data.from,
    p_to: parsed.data.to,
    p_request_id: requestId,
  });
  if (error) throw new ApiError("INTERNAL_ERROR");
  if (!data?.ok) throw fromRpcCode(String(data?.error?.code ?? ""));
  const csv = toCsv(COLUMNS, data.data.rows as Record<string, unknown>[]);
  return new Response(csv, {
    status: 200,
    headers: {
      "Content-Type": "text/csv; charset=utf-8",
      "Content-Disposition": `attachment; filename="auditoria-${parsed.data.from.slice(0, 10)}.csv"`,
    },
  });
});
