import { notFound } from "next/navigation";
import { ActionForm } from "@/server/actions/form";
import { formatDateTime } from "@/server/format";
import { requireSession } from "@/server/session";
import { enqueueHealthCheck } from "./actions";

export const dynamic = "force-dynamic";

const JOB_STATUS: Record<string, string> = { queued: "En cola", running: "En ejecución", completed: "Completado", failed: "Fallido", cancelled: "Cancelado" };

export default async function SystemPage() {
  const { client, user } = await requireSession();
  const { data: own } = await client.from("organization_memberships").select("organization_id").eq("user_id", user.id).eq("status", "active").limit(1);
  const org = own?.[0]?.organization_id;
  if (!org) notFound();
  const [{ data: canRead }, { data: canRun }] = await Promise.all([
    client.rpc("check_permission", { p_organization_id: org, p_permission: "job.read" }),
    client.rpc("check_permission", { p_organization_id: org, p_permission: "job.retry" }),
  ]);
  if (canRead !== true) notFound();
  const [{ data: ws }, { data: jobs }] = await Promise.all([
    client.rpc("worker_status", { p_organization_id: org }),
    client.from("jobs").select("id, job_type, status, attempts, max_attempts, error_code, created_at").eq("organization_id", org).order("created_at", { ascending: false }).limit(30),
  ]);
  const status = (ws as { ok?: boolean; data?: { available: boolean; workers: number } } | null)?.data;
  const workerUp = status?.available === true;
  return (
    <>
      <h1>Sistema</h1>
      <section className="card" aria-labelledby="components">
        <h2 id="components">Componentes</h2>
        <dl className="facts">
          <dt>Base de datos</dt><dd>Disponible (esta página se consultó correctamente)</dd>
          <dt>Worker</dt><dd>{workerUp ? `Disponible (${status?.workers ?? 0})` : "Worker no habilitado"}</dd>
          <dt>Google Drive</dt><dd>No habilitado en Fase 01</dd>
          <dt>IA</dt><dd>No habilitada en Fase 01</dd>
          <dt>Copias de seguridad</dt><dd>No comprobado</dd>
        </dl>
      </section>
      {canRun === true && workerUp && (
        <section className="card">
          <ActionForm action={enqueueHealthCheck} submit="Ejecutar comprobación de salud">
            <input type="hidden" name="organization_id" value={org} />
          </ActionForm>
        </section>
      )}
      <section className="card" aria-labelledby="jobs">
        <h2 id="jobs">Trabajos recientes</h2>
        {!jobs?.length ? <p className="muted">Sin trabajos.</p> : (
          <table className="table">
            <thead><tr><th scope="col">Fecha</th><th scope="col">Tipo</th><th scope="col">Estado</th><th scope="col">Intentos</th><th scope="col">Error</th></tr></thead>
            <tbody>{jobs.map((j) => (
              <tr key={j.id}><td>{formatDateTime(j.created_at)}</td><td><code>{j.job_type}</code></td><td>{JOB_STATUS[j.status] ?? j.status}</td><td>{j.attempts}/{j.max_attempts}</td><td>{j.error_code ?? "—"}</td></tr>
            ))}</tbody>
          </table>
        )}
      </section>
    </>
  );
}
