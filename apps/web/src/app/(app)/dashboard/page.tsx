import Link from "next/link";
import { redirect } from "next/navigation";
import { formatDateTime, show, statusLabel } from "@/server/format";
import { requireSession } from "@/server/session";

export const dynamic = "force-dynamic";

export default async function Dashboard() {
  const { client, user } = await requireSession();
  const { data: memberships } = await client.from("organization_memberships").select("organization_id").eq("user_id", user.id).eq("status", "active");
  if (!memberships?.length) redirect("/access-denied");

  const [{ data: projects }, { data: activity }] = await Promise.all([
    client.from("projects").select("id, code, name, location, lifecycle_status").order("code"),
    client.from("audit_events").select("id, action, created_at, project_id").order("created_at", { ascending: false }).limit(10),
  ]);

  return (
    <>
      <h1>Panel</h1>
      <section aria-labelledby="projects-title" className="card">
        <h2 id="projects-title">Proyectos visibles</h2>
        {!projects?.length ? (
          <p className="muted">No tienes proyectos asignados.</p>
        ) : (
          <table className="table">
            <thead><tr><th scope="col">Código</th><th scope="col">Nombre</th><th scope="col">Ubicación</th><th scope="col">Estado del registro</th></tr></thead>
            <tbody>
              {projects.map((p) => (
                <tr key={p.id}>
                  <td><Link href={`/projects/${p.id}`}>{p.code}</Link></td>
                  <td>{p.name}</td>
                  <td>{show(p.location)}</td>
                  <td>{statusLabel(p.lifecycle_status)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
        <p className="muted small">El avance real no se muestra: no existe línea base validada.</p>
      </section>
      <section aria-labelledby="activity-title" className="card">
        <h2 id="activity-title">Actividad reciente</h2>
        {!activity?.length ? (
          <p className="muted">Sin actividad visible para tu rol.</p>
        ) : (
          <ul className="list">
            {activity.map((e) => <li key={e.id}><code>{e.action}</code> · {formatDateTime(e.created_at)}</li>)}
          </ul>
        )}
      </section>
    </>
  );
}
