import { redirect } from "next/navigation";
import { requireSession } from "@/server/session";

async function accept(formData: FormData): Promise<void> {
  "use server";
  const { client } = await requireSession();
  const token = String(formData.get("token") ?? "");
  const { data } = await client.rpc("accept_invitation", { p_token: token, p_request_id: crypto.randomUUID() });
  redirect(data?.ok ? "/dashboard" : "/access-denied");
}

/** Token is read from the URL fragment by the user and posted; it is never logged or stored by the app. */
export default async function AcceptInvitation() {
  await requireSession();
  return (
    <main className="auth-page">
      <section className="card auth-card">
        <h1>Aceptar invitación</h1>
        <p className="muted">Pega el código de invitación que recibiste por el canal corporativo.</p>
        <form action={accept} className="form">
          <label>Código<input name="token" required minLength={64} maxLength={64} autoComplete="off" /></label>
          <button type="submit" className="btn btn-primary">Aceptar</button>
        </form>
      </section>
    </main>
  );
}
