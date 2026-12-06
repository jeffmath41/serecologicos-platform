import { notFound } from "next/navigation";
import { ActionForm } from "@/server/actions/form";
import { requireSession } from "@/server/session";
import { createProjectAction } from "../actions";

export const dynamic = "force-dynamic";

export default async function NewProject() {
  const { client } = await requireSession();
  const { data: m } = await client.from("organization_memberships").select("organization_id").eq("status", "active").limit(1);
  const org = m?.[0]?.organization_id;
  const { data: can } = org ? await client.rpc("check_permission", { p_organization_id: org, p_permission: "project.create" }) : { data: false };
  if (can !== true) notFound();
  return (
    <>
      <h1>Nuevo proyecto</h1>
      <section className="card">
        <ActionForm action={createProjectAction} submit="Crear proyecto">
          <input type="hidden" name="organization_id" value={org} />
          <label>Código<input name="code" required maxLength={40} placeholder="EJ-PROYECTO" /></label>
          <label>Nombre<input name="name" required maxLength={200} /></label>
          <label>Tipo<input name="project_type" required defaultValue="industrial_biotransformation" maxLength={60} /></label>
          <label>Ubicación<input name="location" maxLength={300} /></label>
        </ActionForm>
        <p className="muted small">El proyecto se crea en «Borrador». Fechas, responsable y presupuesto quedan sin dato hasta confirmarse.</p>
      </section>
    </>
  );
}
