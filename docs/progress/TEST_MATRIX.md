# Matriz de pruebas — Fase 01

Estados: NOT_RUN / PASS / FAIL / BLOCKED (PARTIAL indica que una parte pasó y otra no se ha ejecutado; no cuenta como PASS).
Commit de referencia: `9aa34ef` (rama `feature/phase-01-foundation`, PR #1). Fecha: 2026-12-06.

Entornos DEV remotos (sesión cloud autorizada):
- (a) PostgreSQL 16 + shim de Supabase (`pnpm test:security`, `scripts/db-test.sh`).
- (b) Supabase local: CLI 3.5.0, Postgres 17, Auth y PostgREST. Corre las mismas suites SQL, integración con API (`tests/integration`) y E2E en Chrome (`tests/e2e`, escritorio y Pixel 7).
- CI: GitHub Actions repite (a), (b) y E2E en cada PR.

Las identidades sintéticas con contraseña existen solo en DEV local y **no** sustituyen Google OAuth corporativo. Ninguna prueba se ha ejecutado en STAGING ni en PROD.

| ID | Caso | Estado | Evidencia / nota |
|---|---|---|---|
| T01 | Usuario autorizado OAuth | BLOCKED | Flujo completo con Supabase Auth local (contraseña DEV) PASS. Google OAuth real requiere staging desplegado |
| T02 | Sin invitación | PASS (DB, API, E2E) | redirige a /access-denied; URL directa 404 |
| T03 | Suspendido con token previo | PASS (DB, API, E2E) | la sesión abierta pierde acceso tras la suspensión |
| T04 | Invitación caducada | PASS (DB) | INVITATION_EXPIRED |
| T05 | Invitación reutilizada/concurrente | PASS (Supabase local) | `tests/integration/invitations-concurrency.test.ts`: dos aceptaciones simultáneas → una sola membresía, un rol, un USER.ACTIVATED; token consumido rechazado para cualquiera |
| T06 | Crear proyecto | PASS (DB, E2E) | persistencia + PROJECT.CREATED |
| T07 | Editar proyecto | PASS (DB, E2E) | validación, versión y auditoría |
| T08 | Archivar proyecto | PASS (DB, E2E) | confirmación escrita + motivo; historial conservado |
| T09 | Acceso entre organizaciones | PASS (DB) | lectura, escritura, creación, suspensión, perfiles, módulos y organización |
| T10 | Proyecto no asignado | PASS (DB, API, E2E) | |
| T11 | Escalada de roles | PASS (DB) | autoescalada y asignación privilegiada denegadas |
| T12 | Actor manipulado | PASS (DB) | las RPC no aceptan actor; actor = `auth.uid()` |
| T13 | API sin sesión | PASS (DB, API) | anon sin EXECUTE/SELECT vía PostgREST; rutas de la app redirigen a /login |
| T14 | Consulta directa Supabase | PASS (Supabase local) | UPDATE/INSERT/DELETE vía REST rechazados; UPDATE directo de `feature_flags` denegado |
| T15 | Cambio ilícito de organización/FK | PASS (DB) | FK compuestas, campos no permitidos, organization_id inmutable |
| T16 | Modificar auditoría | PASS (DB) | sin grants; trigger append-only incluso para el owner (no se afirma inmutabilidad absoluta) |
| T17 | Eliminar/fabricar auditoría | PASS (DB) | INSERT/DELETE y `private.audit` denegados |
| T18 | Fallo de auditoría obligatoria | PASS (DB) | un fallo simulado revierte la mutación |
| T19 | Job exitoso | PASS (Supabase local) | resultado + JOB.CREATED/STARTED/COMPLETED; idempotencia |
| T20 | Job fallido | PASS (Supabase local) | error_code visible |
| T21 | Reintento | PASS (Supabase local) | backoff con jitter, límite de intentos, historial en job_attempts |
| T22 | Dos workers | PASS (Supabase local) | una sola reclamación (SKIP LOCKED) |
| T23 | Lease vencido | PASS (Supabase local) | recuperación; el worker antiguo recibe `lease_lost` y no sobrescribe |
| T24 | Payload inválido | PASS (Supabase local) | tipos y parámetros validados; nunca se ejecuta como código |
| T25 | Módulo deshabilitado | PASS (DB, E2E) | módulos futuros no se pueden habilitar ni por RPC (MODULE_NOT_AVAILABLE); módulo base deshabilitado → 404 también por URL directa |
| T26 | Restauración de respaldo | PARTIAL | `scripts/dr-drill.sh` PASS en DEV (15 tablas, checksum de auditoría y RLS idénticos; ruta de restauración 9,2 s). STAGING NOT_RUN |
| T27 | Navegación móvil/teclado | PARTIAL | flujo en Pixel 7 y enlace de salto con teclado PASS; auditoría de accesibilidad completa NOT_RUN |
| T28 | Build de producción | PASS | `pnpm build` local y en CI |
| T29 | Secretos en repositorio/bundle/logs | PASS (DEV, CI) | gitleaks en CI; `pnpm check:bundle` busca patrones y los valores exactos de las claves locales en el bundle del cliente; logs con redacción (unit). Logs de staging NOT_RUN |
| T30 | Alta admin no autorizada | PASS (DB) | |
| T31 | Retirar último administrador | PASS (DB) | |
| T32 | Storage cruzado | NOT_RUN | La Fase 01 no usa Storage: 0 buckets, RLS activa en `storage.objects` y 0 políticas (verificado en Supabase local). Probar cuando exista el primer bucket |
| T33 | Edición concurrente | PASS (DB, API, E2E) | conflicto controlado en la interfaz y en la organización |
| T34 | Redirección OAuth manipulada | PARTIAL | `next=//evil.example` neutralizado; callback de Google real BLOCKED |
| T35 | Identidad, titular y privacidad del repo | FAIL | titular `jeffmath41` (cuenta personal, R-01). El repositorio está **público** desde 2026-12-06 14:32 UTC; el SPEC exige privado (R-12) |
| T36 | Caché entre usuarios | PASS (E2E) | páginas autenticadas y API con `Cache-Control` private/no-store, sin `public` ni `s-maxage` |
| T37 | Exportación de auditoría | PASS (DB, unit, E2E) | permiso `audit.export`, AUDIT.EXPORTED, denegación registrada, CSV con neutralización de fórmulas; ORG_ADMIN → 403 |
| T38 | Worker deshabilitado | PASS (Supabase local, E2E) | encolar rechazado sin worker vivo; /system muestra «Worker no habilitado» |
| T39 | Intento fallido registrado | PASS (DB) | `security_events` persiste aunque no haya mutación |
| T40 | Aislamiento de entornos | NOT_RUN | DEV usa solo claves locales efímeras; ninguna credencial de staging en DEV ni en el repo. Falta verificar staging frente a DEV/PROD |
| T41 | Identidad y MFA del arquitecto | BLOCKED | correo designado (Gmail personal, R-11); falta primer ingreso real y MFA |
| T42 | Arquitecto sin asignación individual | PASS (DB) | |
| T43 | Arquitecto en otra organización | PASS (DB) | |
| T44 | Arquitecto modifica auditoría | PASS (DB) | |
| T45 | Arquitecto exporta auditoría | PARTIAL | RPC y CSV probados con AUDITOR con alcance; prueba con la identidad real del arquitecto BLOCKED |
| T46 | Arquitecto autoasigna roles / aprueba pagos | PASS (DB) | no existen permisos de aprobación |
| T47 | Arquitecto suspendido | PASS (DB) | |
| T48 | Accesos corporativos | BLOCKED | GitHub: cuenta personal pública. Drive: en pausa. Supabase, Vercel y Google Cloud: cuentas del titular sin verificación por el agente |

Resumen (48 casos): 38 PASS · 4 PARTIAL (T26, T27, T34, T45) · 3 BLOCKED (T01, T41, T48) · 2 NOT_RUN (T32, T40) · 1 FAIL (T35).

Pruebas adicionales de hallazgos: S-02 límites de solicitudes PASS (`security_0007`: el 11.º intento de aceptar invitación responde RATE_LIMITED, se registra y no afecta a otro usuario); S-03 CSP con nonce PASS (E2E sin violaciones, nonce distinto por solicitud, todos los scripts con nonce).

Comprobación de sensibilidad: se alteraron expectativas y se añadió una política permisiva de prueba; la suite falló en ambos casos (2026-12-06).
