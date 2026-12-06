import Link from "next/link";
import { show, statusLabel } from "@/server/format";
import { notFound } from "next/navigation";
import { featureEnabled } from "@/server/features";
import { requireSession } from "@/server/session";

export const dynamic = "force-dynamic";

export default async function ProjectsPage({ searchParams }: { searchParams: Promise<{ q?: string; status?: string }> }) {
  const { q = "", status = "" } = await searchParams;
  const { client } = await requireSession();
  let query = client.from("projects").select("id, code, name, location, lifecycle_status, organization_id").order("code").limit(100);
  if (q) query = query.or(`code.ilike.%${q.replace(/[%,()*]/g, "")}%,name.ilike.%${q.replace(/[%,()*]/g, "")}%`);
  if (status) query = query.eq("lifecycle_status", status);
  const { data: projects, error } = await query;
  const orgId = projects?.[0]?.organization_id;
  const { data: memberships } = await client.from("organization_memberships").select("organization_id").eq("status", "active").limit(1);
  const org = orgId ?? memberships?.[0]?.organization_id;
  if (org && !(await featureEnabled(client, org, "project_management_basic"))) notFound();
  const { data: canCreate } = org ? await client.rpc("check_permission", { p_organization_id: org, p_permission: "project.create" }) : { data: false };
  return (
    <>
      <h1>Proyectos</h1>
      <form className="card" role="search" aria-label="Filtrar proyectos">
        <div className="grid2">
          <label>Buscar<input name="q" defaultValue={q} maxLength={60} /></label>
          <label>Estado
            <select name="status" defaultValue={status}>
              <option value="">Todos</option>
              {["draft", "planning", "engineering", "construction", "commissioning", "operational", "on_hold", "completed", "cancelled", "archived"].map((s) => <option key={s} value={s}>{statusLabel(s)}</option>)}
            </select>
          </label>
        </div>
        <button className="btn" type="submit">Filtrar</button>
      </form>
      {canCreate === true && <p><Link className="btn btn-primary" href="/projects/new">Nuevo proyecto</Link></p>}
      <section className="card">
        {error ? <p className="alert">No fue posible cargar los proyectos.</p> : !projects?.length ? <p className="muted">Sin proyectos visibles con estos filtros.</p> : (
          <table className="table">
            <thead><tr><th scope="col">Código</th><th scope="col">Nombre</th><th scope="col">Ubicación</th><th scope="col">Estado</th></tr></thead>
            <tbody>{projects.map((p) => (
              <tr key={p.id}><td><Link href={`/projects/${p.id}`}>{p.code}</Link></td><td>{p.name}</td><td>{show(p.location)}</td><td>{statusLabel(p.lifecycle_status)}</td></tr>
            ))}</tbody>
          </table>
        )}
      </section>
    </>
  );
}
