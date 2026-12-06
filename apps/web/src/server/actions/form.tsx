"use client";
import { useActionState, type ReactNode } from "react";
import type { ActionState } from "./result";

/** Form wrapper with pending state and an accessible live status (no premature success). */
export function ActionForm({ action, children, submit }: {
  action: (prev: ActionState, fd: FormData) => Promise<ActionState>;
  children: ReactNode;
  submit: string;
}) {
  const [state, run, pending] = useActionState<ActionState, FormData>(action, {});
  return (
    <form action={run} className="form">
      {children}
      <button type="submit" className="btn btn-primary" disabled={pending}>{pending ? "Procesando…" : submit}</button>
      <p role="status" aria-live="polite">
        {state.error && <span className="alert">{state.error}</span>}
        {state.ok && <span className="success">{state.message}</span>}
      </p>
      {state.secret && (
        <div className="card secret" role="note">
          <p><strong>Código de invitación (se muestra una sola vez).</strong> Entrégalo por un canal corporativo seguro. No se guarda en la aplicación.</p>
          <code className="token">{state.secret}</code>
        </div>
      )}
    </form>
  );
}
