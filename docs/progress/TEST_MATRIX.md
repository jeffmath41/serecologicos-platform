# Matriz de pruebas — Fase 01

Entornos DEV remotos: (a) PostgreSQL 16 + shim; (b) **Supabase local** (CLI 3.5.0, Postgres 17, Auth, PostgREST) con las mismas suites SQL, prueba de API (`tests/integration`) y E2E en navegador (`tests/e2e`, Chrome). Identidades sintéticas con contraseña solo en DEV local; **no** sustituyen Google OAuth corporativo.
Commit: ver historial de `feature/phase-01-foundation` (bloque G2). Suite: `pnpm test:security` → `supabase/tests/security_0002_g2_authorization.sql`.

| ID | Caso | Estado | Evidencia / nota |
|---|---|---|---|
| T01 | Usuario autorizado OAuth | NOT_RUN | Recorrido completo con Supabase Auth local (contraseña DEV) PASS en navegador; Google OAuth real bloqueado (R-05) |
| T02 | Sin invitación | PASS (DB, API, E2E) | redirige a /access-denied; URL directa 404 |
| T03 | Suspendido con token previo | PASS (DB, API, E2E) | sesión abierta pierde acceso tras suspensión (404) |
| T04 | Invitación caducada | PASS (DB) | INVITATION_EXPIRED |
| T05 | Invitación reutilizada/concurrente | PARTIAL | reuso rechazado en DB y E2E; concurrencia real (dos sesiones simultáneas) pendiente; usa `FOR UPDATE` |
| T06 | Crear proyecto | PASS (DB, E2E) | persistencia + PROJECT.CREATED |
| T07 | Editar proyecto | PASS (DB) | validación, versión y auditoría |
| T08 | Archivar proyecto | PASS (DB, E2E) | confirmación escrita + motivo; historial conservado |
| T09 | Acceso entre organizaciones | PASS (DB) | lectura, escritura, creación, suspensión y perfiles |
| T10 | Proyecto no asignado | PASS (DB, API, E2E) | |
| T11 | Escalada de roles | PASS (DB) | autoescalada y asignación privilegiada denegadas |
| T12 | Actor manipulado | PASS (DB) | las RPC no aceptan actor; actor = `auth.uid()` |
| T13 | API sin sesión | PASS (DB, API) | anon sin EXECUTE/SELECT vía PostgREST; rutas app redirigen a /login |
| T14 | Consulta directa Supabase | PASS (Supabase local) | UPDATE/INSERT/DELETE vía REST rechazados |
| T15 | Cambio ilícito de organización/FK | PASS (DB) | FK compuestas, campo no permitido, organization_id inmutable |
| T16 | Modificar auditoría | PASS (DB) | sin grants; trigger append-only incluso para owner (no se afirma inmutabilidad absoluta) |
| T17 | Eliminar/fabricar auditoría | PASS (DB) | INSERT/DELETE y `private.audit` denegados |
| T18 | Fallo de auditoría obligatoria | PASS (DB) | fallo simulado revierte la mutación |
| T30 | Alta admin no autorizada | PASS (DB) | |
| T31 | Retirar último administrador | PASS (DB) | autorretiro denegado; contador de admins activo |
| T33 | Edición concurrente | PASS (DB, API, E2E) | conflicto controlado en la interfaz |
| T39 | Intento fallido registrado | PASS (DB) | `security_events` persiste aunque no haya mutación |
| T42 | Arquitecto sin asignación individual | PASS (DB) | |
| T43 | Arquitecto en otra organización | PASS (DB) | |
| T44 | Arquitecto modifica auditoría | PASS (DB) | |
| T45 | Arquitecto exporta auditoría | PARTIAL | RPC `export_audit_events` + CSV probado con rol AUDITOR con alcance; prueba específica del arquitecto pendiente de identidad verificada |
| T46 | Arquitecto autoasigna roles / aprueba pagos | PASS (DB) | no existen permisos de aprobación |
| T47 | Arquitecto suspendido | PASS (DB) | |
| T27 | Navegación móvil/teclado | PARTIAL | flujo en viewport Pixel 7 y enlace de salto con teclado PASS; auditoría de accesibilidad completa pendiente |
| T28 | Build producción | PASS | `pnpm build` |
| T34 | Redirección manipulada | PARTIAL | `next=//evil.example` neutralizado; callback OAuth real pendiente |
| T37 | Exportación de auditoría | PASS (DB, unit, E2E) | permiso `audit.export`, registro AUDIT.EXPORTED, denegación registrada, CSV con neutralización de fórmulas; ORG_ADMIN → 403 |
| T19 | Job exitoso | PASS (Supabase local) | resultado + JOB.CREATED/STARTED/COMPLETED; idempotencia |
| T20 | Job fallido | PASS (Supabase local) | error_code visible |
| T21 | Reintento | PASS (Supabase local) | backoff con jitter, límite de intentos, historial en job_attempts |
| T22 | Dos workers | PASS (Supabase local) | una sola reclamación (SKIP LOCKED) |
| T23 | Lease vencido | PASS (Supabase local) | recuperación; worker antiguo recibe `lease_lost` y no sobrescribe |
| T24 | Payload inválido | PASS (Supabase local) | tipos y parámetros validados; nunca se ejecuta como código |
| T38 | Worker deshabilitado | PASS (Supabase local, E2E) | enqueue rechazado sin worker vivo; /system muestra «Worker no habilitado» sin botón |
| T26 | `scripts/dr-drill.sh` | PARTIAL | DEV PASS (conteos, checksum de auditoría y RLS idénticos); staging NOT_RUN |
| T25, T29, T32, T35, T36, T40, T41, T48 | — | NOT_RUN | bloques posteriores o infraestructura externa |

Comprobación de sensibilidad: se alteraron expectativas y se añadió una política permisiva de prueba; la suite falló en ambos casos (2026-12-06).
