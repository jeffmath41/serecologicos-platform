import { notFound } from "next/navigation";
import { ActionForm } from "@/server/actions/form";
import { formatDateTime, one } from "@/server/format";
import { requireFeature } from "@/server/features";
import { requireSession } from "@/server/session";
import { inviteAction, membershipStatusAction, roleAction } from "./actions";

export const dynamic = "force-dynamic";

const ROLE_OPTIONS = ["VIEWER", "ENGINEER", "FINANCE", "PROCUREMENT", "OPERATOR", "AUDITOR", "PROJECT_MANAGER", "EXECUTIVE", "CHIEF_ARCHITECT", "ORG_ADMIN"];
const MEMBERSHIP_LABEL: Record<string, string> = { active: "Activo", suspended: "Suspendido", revoked: "Revocado", invited: "Invitado" };

export default async function UsersPage() {
  const { client, user } = await requireSession();
  const { data: own } = await client.from("organization_memberships").select("organization_id").eq("user_id", user.id).eq("status", "active").limit(1);
  const org = own?.[0]?.organization_id;
  if (!org) notFound();
  await requireFeature(client, org, "user_management");
  const perm = (p: string) => client.rpc("check_permission", { p_organization_id: org, p_permission: p });
  const [{ data: canRead }, { data: canInvite }, { data: canSuspend }, { data: canAssign }] = await Promise.all([perm("user.read"), perm("user.invite"), perm("user.suspend"), perm("role.assign")]);
  if (canRead !== true) notFound();
  const [{ data: members }, { data: invitations }] = await Promise.all([
    client.from("organization_memberships")
      .select("id, user_id, status, joined_at, profiles!organization_memberships_user_id_fkey(display_name, email), membership_roles(roles(code))")
      .eq("organization_id", org).order("created_at").limit(200),
    canInvite === true
      ? client.from("invitations").select("id, email, status, expires_at").eq("organization_id", org).eq("status", "pending").order("created_at", { ascending: false })
      : Promise.resolve({ data: [] as { id: string; email: string; status: string; expires_at: string }[] }),
  ]);

  return (
    <>
      <h1>Usuarios</h1>
      <section className="card">
        <table className="table">
          <thead><tr><th scope="col">Nombre</th><th scope="col">Correo</th><th scope="col">Estado</th><th scope="col">Roles</th></tr></thead>
          <tbody>{members?.map((m) => {
            const p = one<{ display_name: string; email?: string }>(m.profiles);
            const roles = ((m.membership_roles ?? []) as unknown as { roles: unknown }[]).map((r) => one<{ code: string }>(r.roles)?.code).filter(Boolean).join(", ");
            return <tr key={m.id}><td>{p?.display_name ?? "—"}{m.user_id === user.id ? " (tú)" : ""}</td><td>{p?.email ?? "—"}</td><td>{MEMBERSHIP_LABEL[m.status] ?? m.status}</td><td>{roles || "—"}</td></tr>;
          })}</tbody>
        </table>
      </section>

      <div className="grid2">
        {canInvite === true && (
          <section className="card" aria-labelledby="invite">
            <h2 id="invite">Invitar</h2>
            <ActionForm action={inviteAction} submit="Crear invitación">
              <input type="hidden" name="organization_id" value={org} />
              <label>Correo corporativo<input name="email" type="email" required maxLength={200} /></label>
              <label>Rol<select name="role">{ROLE_OPTIONS.map((r) => <option key={r}>{r}</option>)}</select></label>
            </ActionForm>
            <p className="muted small">Sin servicio de envío aprobado: entrega el código manualmente por canal corporativo.</p>
            {!!invitations?.length && (
              <>
                <h3>Pendientes</h3>
                <ul className="list">{invitations.map((i) => <li key={i.id}>{i.email} · vence {formatDateTime(i.expires_at)}</li>)}</ul>
              </>
            )}
          </section>
        )}
        {canSuspend === true && (
          <section className="card" aria-labelledby="status">
            <h2 id="status">Suspender / revocar / reactivar</h2>
            <ActionForm action={membershipStatusAction} submit="Aplicar">
              <label>Usuario<select name="membership_id">{members?.filter((m) => m.user_id !== user.id).map((m) => <option key={m.id} value={m.id}>{one<{ display_name: string; email?: string }>(m.profiles)?.display_name ?? m.id.slice(0, 8)}</option>)}</select></label>
              <label>Nuevo estado<select name="status"><option value="suspended">Suspender</option><option value="revoked">Revocar</option><option value="active">Reactivar</option></select></label>
              <label>Motivo (obligatorio)<input name="reason" required minLength={5} maxLength={1000} /></label>
            </ActionForm>
          </section>
        )}
        {canAssign === true && (
          <section className="card" aria-labelledby="roles">
            <h2 id="roles">Roles</h2>
            <ActionForm action={roleAction} submit="Aplicar">
              <label>Usuario<select name="membership_id">{members?.filter((m) => m.user_id !== user.id && m.status === "active").map((m) => <option key={m.id} value={m.id}>{one<{ display_name: string; email?: string }>(m.profiles)?.display_name ?? m.id.slice(0, 8)}</option>)}</select></label>
              <label>Rol<select name="role">{ROLE_OPTIONS.map((r) => <option key={r}>{r}</option>)}</select></label>
              <label>Acción<select name="grant"><option value="true">Asignar</option><option value="false">Retirar</option></select></label>
              <label>Motivo (obligatorio)<input name="reason" required minLength={5} maxLength={1000} /></label>
            </ActionForm>
            <p className="muted small">Roles privilegiados requieren autorización independiente; nadie puede modificar sus propios roles.</p>
          </section>
        )}
      </div>
    </>
  );
}
