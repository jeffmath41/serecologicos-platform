import { notFound } from "next/navigation";
import { z } from "zod";
import { formatDateTime, one } from "@/server/format";
import { requireFeature } from "@/server/features";
import { requireSession } from "@/server/session";

export const dynamic = "force-dynamic";

const filters = z.object({
  from: z.iso.date().optional().catch(undefined),
  to: z.iso.date().optional().catch(undefined),
  action: z.string().regex(/^[A-Z_]+(\.[A-Z_]+)?$/).max(60).optional().catch(undefined),
  actor: z.uuid().optional().catch(undefined),
  project: z.uuid().optional().catch(undefined),
});

/** Bogotá is UTC-5 without DST: a calendar day maps to a fixed UTC window. */
const dayStart = (d: string) => `${d}T00:00:00-05:00`;
const dayEnd = (d: string) => `${d}T23:59:59.999-05:00`;

/** Last 30 calendar days (Bogotá) as the default export window. */
function defaultExportRange(): { from: string; to: string } {
  const bogota = (ms: number) => new Date(ms - 5 * 3600000).toISOString().slice(0, 10);
  const now = Date.now();
  return { from: bogota(now - 30 * 86400000), to: bogota(now) };
}

export default async function AuditPage({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  const { client, user } = await requireSession();
  const raw = await searchParams;
  const f = filters.parse(Object.fromEntries(Object.entries(raw).map(([k, v]) => [k, Array.isArray(v) ? v[0] : v || undefined])));
  const { data: own } = await client.from("organization_memberships").select("organization_id").eq("user_id", user.id).eq("status", "active").limit(1);
  const org = own?.[0]?.organization_id;
  if (!org) notFound();
  await requireFeature(client, org, "audit_engine");
  const perm = (p: string) => client.rpc("check_permission", { p_organization_id: org, p_permission: p });
  const [{ data: canRead }, { data: canExport }] = await Promise.all([perm("audit.read"), perm("audit.export")]);
  if (canRead !== true) notFound();

  let q = client
    .from("audit_events")
    .select("id, action, actor_type, actor_id, resource_type, resource_id, created_at, reason, project_id, before_data, after_data, request_id, projects(code)")
    .eq("organization_id", org)
    .order("created_at", { ascending: false })
    .limit(100);
  if (f.from) q = q.gte("created_at", dayStart(f.from));
  if (f.to) q = q.lte("created_at", dayEnd(f.to));
  if (f.action) q = q.eq("action", f.action);
  if (f.actor) q = q.eq("actor_id", f.actor);
  if (f.project) q = q.eq("project_id", f.project);

  const [{ data: events, error }, { data: projects }, { data: people }] = await Promise.all([
    q,
    client.from("projects").select("id, code, name").eq("organization_id", org).order("code"),
    client.from("organization_memberships").select("user_id, profiles!organization_memberships_user_id_fkey(display_name)").eq("organization_id", org),
  ]);
  const names = new Map((people ?? []).map((p) => [p.user_id, one<{ display_name: string }>(p.profiles)?.display_name ?? p.user_id.slice(0, 8)]));
  const range = defaultExportRange();
  const exportFrom = f.from ?? range.from;
  const exportTo = f.to ?? range.to;
  const exportHref = `/api/v1/audit/export?${new URLSearchParams({
    organization_id: org,
    from: new Date(dayStart(exportFrom)).toISOString(),
    to: new Date(dayEnd(exportTo)).toISOString(),
    ...(f.project ? { project_id: f.project } : {}),
  })}`;

  return (
    <>
      <h1>Auditoría</h1>
      <section className="card" aria-labelledby="filters">
        <h2 id="filters">Filtros</h2>
        <form method="get" className="form filters">
          <label>Desde<input type="date" name="from" defaultValue={f.from} /></label>
          <label>Hasta<input type="date" name="to" defaultValue={f.to} /></label>
          <label>Acción<input name="action" defaultValue={f.action} placeholder="PROJECT.UPDATED" pattern="[A-Z_]+(\.[A-Z_]+)?" maxLength={60} /></label>
          <label>Actor<select name="actor" defaultValue={f.actor ?? ""}><option value="">Todos</option>{[...names].map(([id, n]) => <option key={id} value={id}>{n}</option>)}</select></label>
          <label>Proyecto<select name="project" defaultValue={f.project ?? ""}><option value="">Todos</option>{projects?.map((p) => <option key={p.id} value={p.id}>{p.code}</option>)}</select></label>
          <button type="submit" className="btn btn-primary">Filtrar</button>
          <a className="btn btn-ghost" href="/audit">Limpiar</a>
        </form>
        {canExport === true
          ? <p><a className="btn" href={exportHref} download>Exportar CSV ({exportFrom} a {exportTo})</a> <span className="muted small">La exportación queda registrada en auditoría. Máximo 366 días y 5.000 filas.</span></p>
          : <p className="muted small">Tu rol no permite exportar auditoría.</p>}
      </section>
      <section className="card">
        {error ? <p className="alert" role="alert">No fue posible cargar los eventos.</p>
          : !events?.length ? <p className="muted">No hay eventos para estos filtros.</p> : (
          <table className="table">
            <thead><tr><th scope="col">Fecha (Bogotá)</th><th scope="col">Acción</th><th scope="col">Actor</th><th scope="col">Proyecto</th><th scope="col">Motivo</th><th scope="col">Detalle</th></tr></thead>
            <tbody>
              {events.map((e) => (
                <tr key={e.id}>
                  <td>{formatDateTime(e.created_at)}</td>
                  <td><code>{e.action}</code></td>
                  <td>{e.actor_type === "system" ? "Sistema" : names.get(e.actor_id ?? "") ?? e.actor_id?.slice(0, 8) ?? "—"}</td>
                  <td>{one<{ code: string }>(e.projects)?.code ?? "—"}</td>
                  <td>{e.reason ?? "—"}</td>
                  <td>
                    <details>
                      <summary>Ver cambios</summary>
                      <dl className="diff">
                        <dt>Recurso</dt><dd>{e.resource_type}{e.resource_id ? ` · ${e.resource_id.slice(0, 8)}` : ""}</dd>
                        <dt>Antes</dt><dd><pre>{e.before_data ? JSON.stringify(e.before_data, null, 2) : "—"}</pre></dd>
                        <dt>Después</dt><dd><pre>{e.after_data ? JSON.stringify(e.after_data, null, 2) : "—"}</pre></dd>
                        <dt>Solicitud</dt><dd>{e.request_id ?? "—"}</dd>
                      </dl>
                    </details>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
        <p className="muted small">Se muestran hasta 100 eventos, del más reciente al más antiguo. Solo ves eventos dentro de tu alcance.</p>
      </section>
    </>
  );
}
