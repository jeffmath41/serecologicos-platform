import { one } from "@/server/format";
import { requireSession } from "@/server/session";

export const dynamic = "force-dynamic";

const STATUS: Record<string, string> = { active: "Activa", suspended: "Suspendida", revoked: "Revocada", invited: "Invitada" };

export default async function ProfilePage() {
  const { client, user } = await requireSession();
  const [{ data: profile }, { data: memberships }] = await Promise.all([
    client.from("profiles").select("display_name, email, job_title, preferred_language").eq("id", user.id).maybeSingle(),
    client.from("organization_memberships").select("id, status, organizations(name), membership_roles(roles(code, name))").eq("user_id", user.id),
  ]);
  const provider = (user.app_metadata?.provider as string | undefined) ?? "desconocido";
  return (
    <>
      <h1>Mi perfil</h1>
      <section className="card">
        <dl className="facts">
          <dt>Nombre</dt><dd>{profile?.display_name ?? "Sin perfil registrado"}</dd>
          <dt>Correo</dt><dd>{profile?.email ?? user.email ?? "—"}</dd>
          <dt>Cargo</dt><dd>{profile?.job_title ?? "No registrado"}</dd>
          <dt>Idioma</dt><dd>{profile?.preferred_language === "en" ? "Inglés" : "Español"}</dd>
          <dt>Proveedor de identidad</dt><dd>{provider === "google" ? "Google" : provider}</dd>
        </dl>
        <p className="muted small">El nombre y el correo provienen de tu cuenta de Google. La verificación en dos pasos se administra en tu cuenta de Google.</p>
      </section>
      <section className="card" aria-labelledby="memberships">
        <h2 id="memberships">Membresías y roles</h2>
        {!memberships?.length ? <p className="muted">No tienes membresías.</p> : (
          <table className="table">
            <thead><tr><th scope="col">Organización</th><th scope="col">Estado</th><th scope="col">Roles</th></tr></thead>
            <tbody>{memberships.map((m) => (
              <tr key={m.id}>
                <td>{one<{ name: string }>(m.organizations)?.name ?? "—"}</td>
                <td>{STATUS[m.status] ?? m.status}</td>
                <td>{((m.membership_roles ?? []) as unknown as { roles: unknown }[]).map((r) => one<{ name: string }>(r.roles)?.name).filter(Boolean).join(", ") || "Sin roles"}</td>
              </tr>
            ))}</tbody>
          </table>
        )}
        <p className="muted small">Nadie puede cambiar sus propios roles. Solicita cambios a un administrador.</p>
      </section>
    </>
  );
}
