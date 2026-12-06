"use client";
import { useActionState } from "react";
import { updateProjectAction, type UpdateState } from "./actions";

interface Props {
  id: string;
  version: number;
  name: string;
  description: string | null;
  location: string | null;
}

export function EditProjectForm(p: Props) {
  const [state, action, pending] = useActionState<UpdateState, FormData>(updateProjectAction, {});
  return (
    <form action={action} className="form" aria-describedby="edit-status">
      <input type="hidden" name="id" value={p.id} />
      <input type="hidden" name="version" value={p.version} />
      <label>Nombre<input name="name" defaultValue={p.name} required maxLength={200} /></label>
      <label>Ubicación<input name="location" defaultValue={p.location ?? ""} maxLength={300} /></label>
      <label>Descripción<textarea name="description" defaultValue={p.description ?? ""} maxLength={5000} rows={3} /></label>
      <label>Motivo del cambio (obligatorio)<input name="reason" required minLength={5} maxLength={1000} /></label>
      <button type="submit" className="btn btn-primary" disabled={pending}>{pending ? "Guardando…" : "Guardar cambios"}</button>
      <p id="edit-status" role="status" aria-live="polite">
        {state.error && <span className="alert">{state.error}</span>}
        {state.ok && <span className="success">Cambio guardado y registrado en auditoría.</span>}
      </p>
    </form>
  );
}
