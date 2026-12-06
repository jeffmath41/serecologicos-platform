import { notFound } from "next/navigation";
import { ActionForm } from "@/server/actions/form";
import { requireSession } from "@/server/session";
import { featureFlagAction, updateOrganizationAction } from "./actions";

export const dynamic = "force-dynamic";

const FLAG_LABEL: Record<string, string> = {
  project_management_basic: "Gestión básica de proyectos",
  user_management: "Gestión de usuarios",
  audit_engine: "Auditoría",
  google_drive_ingestion: "Ingestión de Google Drive",
  knowledge_rag: "Base de conocimiento",
  agent_orchestrator: "Agentes",
  financial_engine: "Finanzas",
  advanced_scheduling: "Cronograma avanzado",
  reporting_engine: "Informes",
  digital_twin: "Gemelo digital",
  industrial_control: "Control industrial",
};
const BASE = new Set(["project_management_basic", "user_management", "audit_engine"]);

export default async function OrganizationPage() {
  const { client, user } = await requireSession();
  const { data: own } = await client.from("organization_memberships").select("organization_id").eq("user_id", user.id).eq("status", "active").limit(1);
  const org = own?.[0]?.organization_id;
  if (!org) notFound();
  const perm = (p: string) => client.rpc("check_permission", { p_organization_id: org, p_permission: p });
  const [{ data: canRead }, { data: canUpdate }, { data: canSettings }] = await Promise.all([perm("organization.read"), perm("organization.update"), perm("settings.update")]);
  if (canRead !== true) notFound();
  const [{ data: o }, { data: flags }] = await Promise.all([
    client.from("organizations").select("id, name, legal_name, slug, tax_id, country_code, timezone, currency, status, version").eq("id", org).single(),
    client.from("feature_flags").select("key, enabled").eq("organization_id", org).order("key"),
  ]);
  if (!o) notFound();
  return (
    <>
      <h1>Organización</h1>
      <div className="grid2">
        <section className="card" aria-labelledby="org-data">
          <h2 id="org-data">Datos</h2>
          <dl className="facts">
            <dt>Nombre</dt><dd>{o.name}</dd>
            <dt>Razón social</dt><dd>{o.legal_name ?? "No registrada"}</dd>
            <dt>NIT</dt><dd>{o.tax_id ?? "No registrado"}</dd>
            <dt>Identificador</dt><dd><code>{o.slug}</code></dd>
            <dt>País / moneda</dt><dd>{o.country_code} · {o.currency}</dd>
            <dt>Zona horaria</dt><dd>{o.timezone}</dd>
          </dl>
          {canUpdate === true && (
            <ActionForm action={updateOrganizationAction} submit="Guardar cambios">
              <input type="hidden" name="organization_id" value={o.id} />
              <input type="hidden" name="version" value={o.version} />
              <label>Nombre<input name="name" defaultValue={o.name} required maxLength={200} /></label>
              <label>Razón social<input name="legal_name" defaultValue={o.legal_name ?? ""} maxLength={300} /></label>
              <label>NIT<input name="tax_id" defaultValue={o.tax_id ?? ""} maxLength={50} /></label>
              <label>Zona horaria<input name="timezone" defaultValue={o.timezone} required maxLength={64} /></label>
              <label>Motivo (obligatorio)<input name="reason" required minLength={5} maxLength={1000} /></label>
            </ActionForm>
          )}
        </section>
        <section className="card" aria-labelledby="modules">
          <h2 id="modules">Módulos</h2>
          <ul className="list">{flags?.map((f) => (
            <li key={f.key}>{FLAG_LABEL[f.key] ?? f.key}: {f.enabled ? <strong>habilitado</strong> : BASE.has(f.key) ? "deshabilitado" : <span className="muted">no disponible en la Fase 01</span>}</li>
          ))}</ul>
          {canSettings === true && (
            <ActionForm action={featureFlagAction} submit="Aplicar">
              <input type="hidden" name="organization_id" value={o.id} />
              <label>Módulo<select name="key">{[...BASE].map((k) => <option key={k} value={k}>{FLAG_LABEL[k]}</option>)}</select></label>
              <label>Estado<select name="enabled"><option value="true">Habilitar</option><option value="false">Deshabilitar</option></select></label>
              <label>Motivo (obligatorio)<input name="reason" required minLength={5} maxLength={1000} /></label>
            </ActionForm>
          )}
          <p className="muted small">Los módulos no cambian los permisos: el servidor sigue verificando roles en cada acción.</p>
        </section>
      </div>
    </>
  );
}
