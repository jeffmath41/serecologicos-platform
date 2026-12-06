/** Display helpers. Unknown values are shown explicitly, never as zero or invented data. */
export const UNKNOWN = "Sin dato confirmado";

const STATUS_LABELS: Record<string, string> = {
  draft: "Borrador (registro inicial)",
  planning: "Planificación",
  engineering: "Ingeniería",
  construction: "Construcción",
  commissioning: "Puesta en marcha",
  operational: "Operación",
  on_hold: "En pausa",
  completed: "Completado",
  cancelled: "Cancelado",
  archived: "Archivado",
  proposed_unvalidated: "Propuesta · no validada",
  validated: "Validada",
  in_progress: "En curso",
};

export function statusLabel(status: string): string {
  return STATUS_LABELS[status] ?? status;
}

export function show(value: string | null | undefined): string {
  return value === null || value === undefined || value === "" ? UNKNOWN : value;
}

export function formatDateTime(iso: string, timeZone = "America/Bogota"): string {
  return new Intl.DateTimeFormat("es-CO", { dateStyle: "medium", timeStyle: "short", timeZone }).format(new Date(iso));
}

/** Embedded PostgREST relations may arrive as an object or a one-element array. */
export function one<T>(value: unknown): T | null {
  if (Array.isArray(value)) return (value[0] as T | undefined) ?? null;
  return (value as T | null) ?? null;
}
