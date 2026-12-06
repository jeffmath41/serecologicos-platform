/** API error contract (SPEC §15): {"error":{"code","message","request_id"}}. No SQL or stack traces. */

export type ErrorCode =
  | "UNAUTHENTICATED"
  | "PERMISSION_DENIED"
  | "PROJECT_ACCESS_DENIED"
  | "NOT_FOUND"
  | "VALIDATION_FAILED"
  | "CONFLICT"
  | "RATE_LIMITED"
  | "NOT_CONFIGURED"
  | "INTERNAL_ERROR";

const STATUS: Record<ErrorCode, number> = {
  UNAUTHENTICATED: 401,
  PERMISSION_DENIED: 403,
  PROJECT_ACCESS_DENIED: 403,
  NOT_FOUND: 404,
  VALIDATION_FAILED: 422,
  CONFLICT: 409,
  RATE_LIMITED: 429,
  NOT_CONFIGURED: 503,
  INTERNAL_ERROR: 500,
};

const MESSAGES: Record<ErrorCode, string> = {
  UNAUTHENTICATED: "Debes iniciar sesión.",
  PERMISSION_DENIED: "No tienes autorización para realizar esta acción.",
  PROJECT_ACCESS_DENIED: "No tienes autorización para acceder a este proyecto.",
  NOT_FOUND: "El recurso no existe o no está disponible.",
  VALIDATION_FAILED: "Los datos enviados no son válidos.",
  CONFLICT: "El recurso cambió o ya existe. Recarga e inténtalo de nuevo.",
  RATE_LIMITED: "Demasiadas solicitudes. Inténtalo más tarde.",
  NOT_CONFIGURED: "El servicio no está configurado en este entorno.",
  INTERNAL_ERROR: "Ocurrió un error interno.",
};

export class ApiError extends Error {
  readonly status: number;
  constructor(
    readonly code: ErrorCode,
    readonly detail?: string,
  ) {
    super(code);
    this.status = STATUS[code];
  }
}

/** Maps the database RPC error codes to the public API contract. Unknown codes are internal. */
export function fromRpcCode(code: string): ApiError {
  switch (code) {
    case "UNAUTHENTICATED":
      return new ApiError("UNAUTHENTICATED");
    case "RATE_LIMITED":
      return new ApiError("RATE_LIMITED");
    case "NOT_FOUND":
    case "INVITATION_INVALID":
      return new ApiError("NOT_FOUND");
    case "PROJECT_ACCESS_DENIED":
      return new ApiError("PROJECT_ACCESS_DENIED");
    case "PERMISSION_DENIED":
    case "PRIVILEGED_ROLE_DENIED":
    case "PRIVILEGED_TARGET_DENIED":
    case "SELF_ASSIGNMENT_DENIED":
    case "SELF_CHANGE_DENIED":
    case "LAST_ADMIN":
    case "EMAIL_NOT_VERIFIED":
    case "INVITATION_EMAIL_MISMATCH":
      return new ApiError("PERMISSION_DENIED", code);
    case "VERSION_CONFLICT":
    case "PROJECT_CODE_CONFLICT":
    case "INVITATION_PENDING":
    case "ALREADY_MEMBER":
      return new ApiError("CONFLICT", code);
    case "VALIDATION_FAILED":
    case "FIELD_NOT_ALLOWED":
    case "REASON_REQUIRED":
    case "INVALID_TRANSITION":
    case "ROLE_NOT_FOUND":
    case "MEMBERSHIP_NOT_ACTIVE":
    case "PROJECT_ARCHIVED":
    case "INVITATION_EXPIRED":
    case "INVITATION_NOT_PENDING":
      return new ApiError("VALIDATION_FAILED", code);
    default:
      return new ApiError("INTERNAL_ERROR");
  }
}

export function errorResponse(error: unknown, requestId: string): Response {
  const apiError = error instanceof ApiError ? error : new ApiError("INTERNAL_ERROR");
  const body: { error: { code: string; message: string; request_id: string; reason?: string } } = {
    error: { code: apiError.code, message: MESSAGES[apiError.code], request_id: requestId },
  };
  // Only allow-listed domain reasons (never raw database text) are surfaced.
  if (apiError.detail && apiError.status < 500) body.error.reason = apiError.detail;
  return Response.json(body, {
    status: apiError.status,
    headers: { "Cache-Control": "no-store", "X-Request-Id": requestId },
  });
}
