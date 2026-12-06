/** Shared mapping of RPC results to user-facing Spanish messages for Server Actions. */
export interface ActionState {
  error?: string;
  ok?: boolean;
  message?: string;
  /** One-time secret to display (e.g. invitation code). Never logged or persisted. */
  secret?: string;
}

const MESSAGES: Record<string, string> = {
  VERSION_CONFLICT: "Otra persona modificó el registro. Recarga la página para ver la versión actual.",
  PROJECT_ACCESS_DENIED: "No tienes permiso para esta acción.",
  PERMISSION_DENIED: "No tienes permiso para esta acción.",
  PRIVILEGED_ROLE_DENIED: "Asignar ese rol requiere una autorización independiente.",
  PRIVILEGED_TARGET_DENIED: "No puedes modificar a un usuario con rol privilegiado.",
  SELF_ASSIGNMENT_DENIED: "No puedes modificar tus propios roles.",
  SELF_CHANGE_DENIED: "No puedes cambiar el estado de tu propia cuenta.",
  LAST_ADMIN: "No se puede retirar al último administrador activo.",
  NOT_FOUND: "El registro no existe o no está disponible.",
  PROJECT_ARCHIVED: "El proyecto está archivado.",
  PROJECT_CODE_CONFLICT: "Ya existe un proyecto con ese código.",
  INVALID_TRANSITION: "Ese cambio de estado no está permitido desde el estado actual.",
  REASON_REQUIRED: "Indica el motivo (mínimo 5 caracteres).",
  INVITATION_PENDING: "Ya existe una invitación pendiente para ese correo.",
  ALREADY_MEMBER: "Esa persona ya es miembro de la organización.",
  MEMBERSHIP_NOT_ACTIVE: "La membresía no está activa.",
  ROLE_NOT_FOUND: "El rol no existe.",
  VALIDATION_FAILED: "Los datos no son válidos.",
  FIELD_NOT_ALLOWED: "Se intentó modificar un campo no permitido.",
  RATE_LIMITED: "Demasiadas solicitudes seguidas. Espera unos minutos e inténtalo de nuevo.",
  MODULE_NOT_AVAILABLE: "Ese módulo no está disponible en la Fase 01.",
};

export function rpcState(data: unknown, error: unknown, successMessage: string): ActionState {
  if (error) return { error: "No fue posible completar la acción." };
  const r = data as { ok?: boolean; error?: { code?: string } } | null;
  if (!r?.ok) return { error: MESSAGES[r?.error?.code ?? ""] ?? "No fue posible completar la acción." };
  return { ok: true, message: successMessage };
}
