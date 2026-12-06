import { notFound } from "next/navigation";
import { one } from "@/server/format";
import { requireSession } from "@/server/session";

export const dynamic = "force-dynamic";

export default async function RolesPage() {
  const { client, user } = await requireSession();
  const { data: own } = await client.from("organization_memberships").select("organization_id").eq("user_id", user.id).eq("status", "active").limit(1);
  const org = own?.[0]?.organization_id;
  if (!org) notFound();
  const { data: canRead } = await client.rpc("check_permission", { p_organization_id: org, p_permission: "user.read" });
  if (canRead !== true) notFound();
  const [{ data: roles }, { data: permissions }] = await Promise.all([
    client.from("roles").select("id, code, name, is_privileged, organization_id, role_permissions(permissions(code))").eq("status", "active").order("is_privileged", { ascending: false }).order("code"),
    client.from("permissions").select("code, description").order("code"),
  ]);
  const grants = new Map((roles ?? []).map((r) => [r.id, new Set(((r.role_permissions ?? []) as unknown as { permissions: unknown }[]).map((rp) => one<{ code: string }>(rp.permissions)?.code))]));
  return (
    <>
      <h1>Roles y permisos</h1>
      <p className="muted">Matriz vigente, leída de la base de datos. Los cambios de roles de una persona se hacen en Usuarios y quedan auditados. La matriz no se edita desde la interfaz en la Fase 01.</p>
      <section className="card table-scroll">
        <table className="table matrix">
          <caption className="sr-only">Permisos por rol</caption>
          <thead><tr><th scope="col">Permiso</th>{roles?.map((r) => <th key={r.id} scope="col" title={r.name}>{r.code}{r.is_privileged ? " *" : ""}</th>)}</tr></thead>
          <tbody>{permissions?.map((p) => (
            <tr key={p.code}>
              <th scope="row"><code>{p.code}</code><br /><span className="muted small">{p.description}</span></th>
              {roles?.map((r) => <td key={r.id}>{grants.get(r.id)?.has(p.code) ? <span aria-label="Concedido">✓</span> : <span aria-label="No concedido" className="muted">·</span>}</td>)}
            </tr>
          ))}</tbody>
        </table>
        <p className="muted small">* Rol privilegiado: su asignación requiere autorización independiente.</p>
      </section>
    </>
  );
}
