import Link from "next/link";

export default function AccessDenied() {
  return (
    <main className="auth-page">
      <section className="card auth-card">
        <h1>Acceso no autorizado</h1>
        <p>Tu cuenta no tiene una membresía activa en esta organización o no tienes permiso para este recurso.</p>
        <p className="muted">Si recibiste una invitación, ábrela con el mismo correo con el que inicias sesión.</p>
        <Link href="/login" className="btn">Volver al inicio de sesión</Link>
      </section>
    </main>
  );
}
