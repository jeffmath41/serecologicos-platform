import { formatDateTime } from "@/server/format";
import { requireSession } from "@/server/session";

export const dynamic = "force-dynamic";

export default async function AuditPage() {
  const { client } = await requireSession();
  const { data: events } = await client
    .from("audit_events")
    .select("id, action, actor_type, actor_id, resource_type, created_at, reason, project_id")
    .order("created_at", { ascending: false })
    .limit(50);
  return (
    <>
      <h1>Auditoría</h1>
      <section className="card">
        {!events?.length ? <p className="muted">No hay eventos visibles para tu rol.</p> : (
          <table className="table">
            <thead><tr><th scope="col">Fecha (Bogotá)</th><th scope="col">Acción</th><th scope="col">Actor</th><th scope="col">Recurso</th><th scope="col">Motivo</th></tr></thead>
            <tbody>
              {events.map((e) => (
                <tr key={e.id}>
                  <td>{formatDateTime(e.created_at)}</td>
                  <td><code>{e.action}</code></td>
                  <td>{e.actor_type === "system" ? "Sistema" : e.actor_id?.slice(0, 8)}</td>
                  <td>{e.resource_type}</td>
                  <td>{e.reason ?? "—"}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
        <p className="muted small">Filtros y exportación CSV: pendientes (bloque G3).</p>
      </section>
    </>
  );
}
