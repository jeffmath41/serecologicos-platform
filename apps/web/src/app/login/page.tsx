import { devLoginEnabled, safeNextPath } from "@/server/session";
import { getSupabaseConfig } from "@/server/supabase";
import { devSignIn, signInWithGoogle } from "./actions";

const ERRORS: Record<string, string> = {
  denied: "No fue posible iniciar sesión.",
  invalid: "Revisa los datos ingresados.",
  not_configured: "La autenticación no está configurada en este entorno.",
  oauth_unavailable: "El inicio de sesión con Google no está disponible en este entorno.",
  disabled: "Este método de acceso no está habilitado.",
  callback: "No fue posible validar el inicio de sesión.",
};

export default async function LoginPage({ searchParams }: { searchParams: Promise<Record<string, string | undefined>> }) {
  const params = await searchParams;
  const next = safeNextPath(params.next);
  const configured = getSupabaseConfig() !== null;
  const error = params.error ? ERRORS[params.error] ?? ERRORS.denied : null;
  return (
    <main className="auth-page">
      <section className="card auth-card" aria-labelledby="login-title">
        <h1 id="login-title">SERECOLÓGICOS</h1>
        <p className="muted">Acceso corporativo. Solo para personas invitadas.</p>
        {error && <p role="alert" className="alert">{error}</p>}
        {!configured ? (
          <p className="alert">La autenticación no está configurada en este entorno.</p>
        ) : (
          <form action={signInWithGoogle}>
            <input type="hidden" name="next" value={next} />
            <button type="submit" className="btn btn-primary">Continuar con Google</button>
          </form>
        )}
        {devLoginEnabled() && (
          <details className="dev-login">
            <summary>Acceso DEV con identidades sintéticas</summary>
            <p className="muted">Solo entorno local de desarrollo. No valida OAuth corporativo.</p>
            <form action={devSignIn} className="form">
              <input type="hidden" name="next" value={next} />
              <label>Correo<input name="email" type="email" required autoComplete="username" /></label>
              <label>Contraseña<input name="password" type="password" required autoComplete="current-password" /></label>
              <button type="submit" className="btn">Entrar (DEV)</button>
            </form>
          </details>
        )}
      </section>
    </main>
  );
}
