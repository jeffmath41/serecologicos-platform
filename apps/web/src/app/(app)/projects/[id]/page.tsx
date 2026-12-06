import { notFound } from "next/navigation";
import { z } from "zod";
import { formatDateTime, one, show, statusLabel } from "@/server/format";
import { requireSession } from "@/server/session";
import { ActionForm } from "@/server/actions/form";
import { archiveProjectAction, changeStatusAction, setMemberAction } from "../actions";
import { EditProjectForm } from "./edit-form";

const NEXT_STATES: Record<string, string[]> = {
  draft: ["planning", "on_hold", "cancelled"], planning: ["engineering", "on_hold", "cancelled"],
  engineering: ["construction", "on_hold", "cancelled"], construction: ["commissioning", "on_hold", "cancelled"],
  commissioning: ["operational", "on_hold", "cancelled"], operational: ["completed", "on_hold"],
  on_hold: ["planning", "engineering", "construction", "commissioning", "operational", "cancelled"],
};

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

  const perm = (p: string) => client.rpc("check_permission", { p_organization_id: project.organization_id, p_permission: p, p_project_id: id });
  const [{ data: canEdit }, { data: canArchive }, { data: canMembers }, { data: members }, { data: orgMembers }, { data: history }] = await Promise.all([
    perm("project.update"),
    perm("project.archive"),
    perm("project.members.manage"),
    client.from("project_members").select("membership_id, status").eq("project_id", id).eq("status", "active"),
    client.from("organization_memberships").select("id, status, profiles!organization_memberships_user_id_fkey(display_name, email)").eq("organization_id", project.organization_id).eq("status", "active"),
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
      {canEdit === true && !project.archived_at && (NEXT_STATES[project.lifecycle_status]?.length ?? 0) > 0 && (
        <section className="card" aria-labelledby="status">
          <h2 id="status">Cambiar estado</h2>
          <ActionForm action={changeStatusAction} submit="Cambiar estado">
            <input type="hidden" name="id" value={project.id} />
            <input type="hidden" name="version" value={project.version} />
            <label>Nuevo estado<select name="status" required>{NEXT_STATES[project.lifecycle_status]!.map((s) => <option key={s} value={s}>{statusLabel(s)}</option>)}</select></label>
            <label>Motivo (obligatorio)<input name="reason" required minLength={5} maxLength={1000} /></label>
          </ActionForm>
        </section>
      )}
      <section className="card" aria-labelledby="members">
        <h2 id="members">Miembros del proyecto</h2>
        {!members?.length ? <p className="muted">Sin miembros asignados (o sin permiso para verlos).</p> : (
          <ul className="list">
            {members.map((m) => {
              const om = orgMembers?.find((o) => o.id === m.membership_id);
              const prof = one<{ display_name: string }>(om?.profiles);
              return (
                <li key={m.membership_id}>
                  {prof?.display_name ?? "Miembro"}
                  {canMembers === true && (
                    <ActionForm action={setMemberAction} submit="Retirar">
                      <input type="hidden" name="id" value={project.id} />
                      <input type="hidden" name="membership_id" value={m.membership_id} />
                      <input type="hidden" name="active" value="false" />
                    </ActionForm>
                  )}
                </li>
              );
            })}
          </ul>
        )}
        {canMembers === true && !!orgMembers?.length && (
          <ActionForm action={setMemberAction} submit="Asignar al proyecto">
            <input type="hidden" name="id" value={project.id} />
            <input type="hidden" name="active" value="true" />
            <label>Miembro de la organización
              <select name="membership_id" required>
                {orgMembers.filter((o) => !members?.some((m) => m.membership_id === o.id)).map((o) => (
                  <option key={o.id} value={o.id}>{one<{ display_name: string; email?: string }>(o.profiles)?.display_name ?? o.id.slice(0, 8)}</option>
                ))}
              </select>
            </label>
          </ActionForm>
        )}
      </section>
      {canArchive === true && !project.archived_at && (
        <section className="card" aria-labelledby="archive">
          <h2 id="archive">Archivar</h2>
          <p className="muted">Archivar no borra el proyecto ni su historial; lo deja de solo lectura.</p>
          <ActionForm action={archiveProjectAction} submit="Archivar proyecto">
            <input type="hidden" name="id" value={project.id} />
            <input type="hidden" name="version" value={project.version} />
            <label>Motivo (obligatorio)<input name="reason" required minLength={5} maxLength={1000} /></label>
            <label>Escribe ARCHIVAR para confirmar<input name="confirm" required autoComplete="off" /></label>
          </ActionForm>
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
