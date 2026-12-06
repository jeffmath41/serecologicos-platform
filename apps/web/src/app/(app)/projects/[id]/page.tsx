import { notFound } from "next/navigation";
import { z } from "zod";
import { formatDateTime, show, statusLabel } from "@/server/format";
import { requireSession } from "@/server/session";
import { EditProjectForm } from "./edit-form";

export const dynamic = "force-dynamic";

export default async function ProjectPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  if (!z.uuid().safeParse(id).success) notFound();
  const { client } = await requireSession();
  // RLS decides visibility: an unauthorized project is indistinguishable from a missing one.
  const { data: project } = await client
    .from("projects")
    .select("id, organization_id, code, name, description, location, project_type, lifecycle_status, planned_start_date, planned_end_date, actual_start_date, actual_end_date, manager_user_id, version, archived_at, project_phases(code, name, sequence, status)")
    .eq("id", id)
    .maybeSingle();
  if (!project) notFound();

  const [{ data: canEdit }, { data: history }] = await Promise.all([
    client.rpc("check_permission", { p_organization_id: project.organization_id, p_permission: "project.update", p_project_id: id }),
    client.from("audit_events").select("id, action, created_at, reason, before_data, after_data").eq("project_id", id).order("created_at", { ascending: false }).limit(20),
  ]);
  const phases = [...((project.project_phases as { code: string; name: string; sequence: number; status: string }[]) ?? [])].sort((a, b) => a.sequence - b.sequence);

  return (
    <>
      <h1>{project.code} · {project.name}</h1>
      <section className="card" aria-labelledby="facts">
        <h2 id="facts">Ficha</h2>
        <dl className="facts">
          <dt>Estado del registro</dt><dd>{statusLabel(project.lifecycle_status)}</dd>
          <dt>Ubicación</dt><dd>{show(project.location)}</dd>
          <dt>Descripción</dt><dd>{show(project.description)}</dd>
          <dt>Inicio planificado</dt><dd>{show(project.planned_start_date)}</dd>
          <dt>Fin planificado</dt><dd>{show(project.planned_end_date)}</dd>
          <dt>Responsable</dt><dd>{project.manager_user_id ? "Asignado" : "Sin responsable asignado"}</dd>
          <dt>Versión</dt><dd>{project.version}</dd>
        </dl>
        <p className="muted small">«Borrador» indica la inicialización del registro, no el avance real del proyecto.</p>
      </section>
      <section className="card" aria-labelledby="phases">
        <h2 id="phases">Etapas</h2>
        {phases.length ? (
          <ol className="list">{phases.map((ph) => <li key={ph.code}>{ph.name} · <span className="muted">{statusLabel(ph.status)}</span></li>)}</ol>
        ) : <p className="muted">Sin etapas definidas.</p>}
      </section>
      {canEdit === true && !project.archived_at && (
        <section className="card" aria-labelledby="edit">
          <h2 id="edit">Editar</h2>
          <EditProjectForm id={project.id} version={project.version} name={project.name} description={project.description} location={project.location} />
        </section>
      )}
      <section className="card" aria-labelledby="history">
        <h2 id="history">Historial</h2>
        {!history?.length ? <p className="muted">Sin eventos visibles para tu rol.</p> : (
          <ul className="list">
            {history.map((e) => (
              <li key={e.id}><code>{e.action}</code> · {formatDateTime(e.created_at)}{e.reason ? ` · Motivo: ${e.reason}` : ""}</li>
            ))}
          </ul>
        )}
      </section>
    </>
  );
}
