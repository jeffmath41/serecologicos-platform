import Link from "next/link";
import type { ReactNode } from "react";
import { signOut } from "@/app/login/actions";
import { requireSession } from "@/server/session";

const NAV = [
  { href: "/dashboard", label: "Panel" },
  { href: "/projects", label: "Proyectos" },
  { href: "/audit", label: "Auditoría" },
  { href: "/settings/users", label: "Usuarios" },
  { href: "/settings/roles", label: "Roles" },
  { href: "/settings/organization", label: "Organización" },
  { href: "/system", label: "Sistema" },
  { href: "/profile", label: "Mi perfil" },
];

export default async function AppLayout({ children }: { children: ReactNode }) {
  const { client, user } = await requireSession();
  const { data: memberships } = await client
    .from("organization_memberships")
    .select("status, organizations(name)")
    .eq("user_id", user.id)
    .eq("status", "active");
  const org = (memberships?.[0]?.organizations as { name: string } | null | undefined)?.name;
  const env = process.env.APP_ENV ?? "development";
  return (
    <div className="shell">
      <a className="skip-link" href="#main">Saltar al contenido</a>
      {env !== "production" && <div className="env-banner" role="status">Entorno {env.toUpperCase()} · datos sintéticos</div>}
      <header className="topbar">
        <span className="brand">SERECOLÓGICOS</span>
        <span className="muted">{org ?? "Sin organización activa"}</span>
        <form action={signOut}><button className="btn btn-ghost" type="submit">Cerrar sesión</button></form>
      </header>
      <div className="body">
        <nav aria-label="Navegación principal" className="sidebar">
          <ul>
            {NAV.map((n) => <li key={n.href}><Link href={n.href}>{n.label}</Link></li>)}
          </ul>
          <p className="muted small">Módulos futuros (no habilitados): documentos, finanzas, cronograma, informes.</p>
        </nav>
        <main id="main" className="content">{children}</main>
      </div>
    </div>
  );
}
