# Estado de implementación — Fase 01

## Bloque 1 — Etapa A: verificación e inicialización Greenfield
- **Requisitos afectados:** F01-01, F01-18 (parcial)
- **Estado:** IN_PROGRESS
- **Cambios y archivos:** README, CLAUDE, SECURITY, CONTRIBUTING, CHANGELOG, ROADMAP, .gitignore, .env.example, specs/01_PLATFORM_FOUNDATION_CLOUD_V1.3.md, docs/audit/PHASE_01_REPOSITORY_INITIALIZATION.md, docs/progress/REQUIREMENTS_TRACEABILITY.md
- **Comandos y resultados reales:** `gh api user` → `jeffmath41` (User); creación del repo vía API → privado, `main`; herramientas: Node 22.23.5, pnpm 10.28.0, Docker 29.9.3, psql 16.15, Supabase CLI ausente.
- **Pruebas:** T35 parcial (titular y privacidad verificados; titular no corporativo). Resto NOT_RUN.
- **Evidencias:** commit inicial en `main`.
- **Decisiones y desviaciones:** titular personal `jeffmath41` designado por el interlocutor (R-01).
- **Riesgos y bloqueos:** expediente Drive en ingetechcol@gmail.com no accesible desde el conector actual (conectado a otra cuenta). Prompt de aplicación aún no versionado en `specs/`. MASTER SPEC inexistente.
- **Costes autorizados:** ninguno.
- **Siguiente acción:** Etapa B (ADR, versiones verificadas, scaffold) → G1.

## Bloque 2 — Etapa B: arquitectura, scaffold y migración inicial (G1)
- **Requisitos afectados:** F01-02, F01-04 (parcial), F01-07 (catálogo), F01-13 (liveness), F01-14 (cabeceras), F01-17
- **Estado:** IN_PROGRESS (G1 técnico superado en DEV; ADR sin aprobar)
- **Cambios y archivos:** ADR-001..006; workspace pnpm; `apps/web` (Next.js 16.5, TS estricto, validación de entorno, `/api/health/live`, cabeceras de seguridad); `supabase/migrations/20261206000001_core_identity_and_rbac.sql`; shim DEV; `scripts/db-reset.sh`, `scripts/db-test.sh`; pruebas unitarias y SQL; `docs/operations/REMOTE_DEVELOPMENT.md`.
- **Comandos y resultados reales (2026-12-06):** `pnpm install --frozen-lockfile` OK · `pnpm lint` 0 problemas · `pnpm typecheck` OK · `pnpm test` 3/3 · `pnpm test:integration` PASS (migración aplicada en DB vacía, catálogo, RLS activado en todas las tablas, FK compuesta y trigger de alcance rechazan cruces entre organizaciones) · `pnpm test:security` PASS (anon/authenticated sin acceso antes de políticas) · `pnpm build` OK.
- **Pruebas:** T28 PASS (build DEV). T15 parcial (FK compuesta en membership_roles). Resto NOT_RUN.
- **Decisiones y desviaciones:** DB DEV es PostgreSQL 16 con shim de Supabase, no Supabase real (ADR-002). TypeScript 6.0.3 por compatibilidad con eslint-config-next. Sin Tailwind/Radix aún: se añadirán con la UI real (G3).
- **Riesgos y bloqueos:** R-01 titular personal; protección de `main` inactiva; Drive bloqueado (conector en otra cuenta); Supabase/Vercel/GCP sin titular.
- **Costes autorizados:** ninguno.
- **Siguiente acción:** Bloque 3 — proyectos, auditoría transaccional, invitaciones y políticas RLS + `requirePermission` (G2).

## Bloque 3 — RBAC/RLS, proyectos, invitaciones y auditoría transaccional (G2)
- **Requisitos afectados:** F01-04, F01-06, F01-07, F01-08, F01-09 (DB), F01-11 (DB), F01-17
- **Estado:** IN_PROGRESS — G2 de base de datos superado en DEV; servidor (`requirePermission`) y OAuth real pendientes
- **Cambios y archivos:** `supabase/migrations/20261206000002_projects_audit_rls.sql` (projects, project_members, project_phases, invitations, audit_events, security_events; matriz rol→permiso; políticas RLS; RPC auditadas); `supabase/tests/security_0002_g2_authorization.sql`; `docs/architecture/PERMISSIONS_MATRIX.md`; `docs/progress/TEST_MATRIX.md`.
- **Comandos y resultados reales (2026-12-06):** `pnpm test:integration` PASS · `pnpm test:security` PASS · prueba de sensibilidad: la suite falla al alterar expectativas o al añadir una política permisiva.
- **Pruebas:** ver TEST_MATRIX (PASS en DB: T02–T04, T06–T18, T30, T31, T33, T39, T42–T44, T46, T47; PARTIAL: T05, T45).
- **Decisiones y desviaciones:** mutaciones solo vía RPC SECURITY DEFINER; denegaciones devuelven error (sin excepción) para conservar `security_events`. Token de invitación = 2×UUIDv4 (244 bits) con hash SHA-256 nativo, sin depender del esquema de extensiones. Entrega de invitaciones manual por administrador (sin canal de envío aprobado).
- **Riesgos y bloqueos:** Drive en espera por decisión de Jeff Math (2026-12-06): expediente solo en GitHub. R-01 titular personal. Protección de `main` inactiva. Supabase/OAuth/Vercel sin titular.
- **Costes autorizados:** ninguno.
- **Siguiente acción:** capa de servidor (`requirePermission`, cliente Supabase SSR, errores API) y bootstrap idempotente; después UI y primer flujo vertical.

## Bloque 4 — Capa de servidor y bootstrap
- **Requisitos afectados:** F01-05 (parcial), F01-06, F01-07, F01-13, F01-15 (contratos)
- **Estado:** IN_PROGRESS
- **Cambios y archivos:** migración 0003 (`check_permission`, `private.bootstrap_organization`, invitaciones emitidas por sistema); `apps/web/src/server/` (`requirePermission`, `resolveContext`, contrato de errores §15, logger JSON con redacción, cliente Supabase SSR con clave publicable); rutas `/api/health/ready`, `/api/v1/me`; `docs/operations/USER_ADMINISTRATION.md`.
- **Comandos y resultados reales (2026-12-06):** lint OK · typecheck OK · `pnpm test` 10/10 · `pnpm test:integration` PASS (bootstrap idempotente, nulos, fases no validadas, deshabilitado tras admin, ORG_ADMIN sin `audit.export`) · `pnpm test:security` PASS · build OK · arranque: `/api/health/live` 200, `/api/health/ready` 503 `not_configured`, `/api/v1/me` 503 `NOT_CONFIGURED` con request_id; cabeceras CSP/X-Frame-Options presentes.
- **Pruebas:** T13 (API sin configuración/sesión) parcial; T28 PASS. Sin Supabase Auth real no hay sesión que probar.
- **Decisiones y desviaciones:** ORG_ADMIN sin `audit.export` (SPEC §9; revisable). Clave secreta de Supabase no se usa en ninguna ruta.
- **Riesgos y bloqueos:** igual que bloque 3. 
- **Costes autorizados:** ninguno.
- **Siguiente acción:** levantar Supabase local (CLI en Docker, DEV) para el primer flujo vertical con Auth real local; UI de login, dashboard y proyecto UBT.

## Bloque 5 — Primer flujo vertical (Supabase local + interfaz)
- **Requisitos afectados:** F01-05 (parcial), F01-06, F01-09, F01-10 (parcial), F01-11, F01-17
- **Estado:** IN_PROGRESS — flujo vertical VERIFIED en DEV local; OAuth corporativo pendiente
- **Cambios y archivos:** `supabase/config.jsonc` (registro público deshabilitado; studio, realtime, SMTP local, edge y analytics apagados; redirect `/auth/callback`), `supabase/seed.sql` (vacío), `scripts/supabase-test.sh`; interfaz: `proxy.ts` (sesión), `/login` (Google + acceso DEV sintético solo con APP_ENV=development y Supabase en loopback), `/auth/callback` (PKCE, redirección relativa), `/access-denied`, `/dashboard`, `/projects/[id]` (ficha, etapas no validadas, edición con motivo, historial), `/audit`, `/invitations/accept`; pruebas `tests/integration/vertical-flow.test.ts`, `tests/e2e/*`, `playwright.config.ts`.
- **Comandos y resultados reales (2026-12-06):** `supabase start` aplicó 0001–0003 en Postgres 17 · suites SQL PASS en Supabase local · `vitest tests/integration` 6/6 · `PW_CHROME_PATH=/usr/bin/google-chrome pnpm test:e2e` 7/7 (desktop + móvil) · lint, typecheck, unit 10/10, build OK.
- **Recorrido verificado:** usuario autorizado entra → ve UBT en borrador con datos desconocidos explícitos → edita con motivo → la transacción persiste y audita → el evento aparece en historial y en /audit → usuario sin membresía es rechazado (UI, URL directa 404, API vacía).
- **Decisiones y desviaciones:** CSS propio sobrio en lugar de Tailwind/Radix por ahora (sin dependencias adicionales; revisable en G3). Playwright usa el Chrome del entorno (la descarga de navegadores está bloqueada por el proxy).
- **Riesgos y bloqueos:** R-01, R-02, R-03 (Drive en espera), R-05 (Google OAuth/Supabase/Vercel sin titular), R-06.
- **Costes autorizados:** ninguno.
- **Siguiente acción:** G3 — proyectos (crear/listar/miembros/estado/archivar en UI), administración de usuarios e invitaciones, filtros y exportación CSV segura de auditoría, estados vacío/error.

## Bloque 6 — G3 parcial: gestión en la interfaz y exportación de auditoría
- **Requisitos afectados:** F01-06, F01-09, F01-10, F01-11
- **Estado:** IN_PROGRESS
- **Cambios y archivos:** migración 0004 (`export_audit_events`, registra AUDIT.EXPORTED); `/api/v1/audit/export` (CSV UTF-8, neutralización de fórmulas); `/projects` (búsqueda y filtro por estado), `/projects/new`, ficha con cambio de estado (transiciones permitidas + motivo), miembros (asignar/retirar), archivado con confirmación escrita; `/settings/users` (listado, invitación con código mostrado una sola vez, suspender/revocar/reactivar, asignar/retirar roles con motivo).
- **Comandos y resultados reales (2026-12-06):** unit 12/12 · integración (Postgres+shim, Supabase local, API 6/6) PASS · seguridad PASS · E2E 9/9 (desktop + móvil) · lint, typecheck y build OK.
- **Pruebas:** T03, T05 (parcial), T06, T08, T37 ampliadas a E2E.
- **Decisiones y desviaciones:** ORG_ADMIN no exporta auditoría (SPEC §9). Los formularios se reinician tras cada envío (comportamiento de React 19).
- **Riesgos y bloqueos:** sin cambios.
- **Costes autorizados:** ninguno.
- **Siguiente acción:** filtros de auditoría y botón de exportación en UI; `/settings/roles`, `/settings/organization`, `/profile`; cola de trabajos y worker (F01-12); CI (F01-15).

## Bloque 7 — Cola persistente y worker de prueba (F01-12)
- **Requisitos afectados:** F01-12, F01-13 (estado), F01-17
- **Estado:** VERIFIED en DEV local (capacidad de producción pendiente: no hay worker de producción autorizado)
- **Cambios y archivos:** migración 0005 (jobs, job_attempts, worker_heartbeats, rol `sereco_worker`, `enqueue_job`/`cancel_job`/`retry_job`/`worker_status`, `private.claim_job`/`heartbeat_job`/`finish_job`); `services/workers` (Node 22 con strip-types, `pg`, handlers `system.*` sin IA ni acciones externas, `WORKER_ENABLED=false` por defecto); `/system`; `tests/integration/jobs.test.ts`.
- **Comandos y resultados reales (2026-12-06):** integración 15/15 (API 6 + cola 9) + suites SQL PASS · seguridad PASS · E2E 10/10 · lint, typecheck, build OK.
- **Decisiones y desviaciones:** el worker se conecta con un usuario de base de datos que hereda `sereco_worker` (solo EXECUTE de funciones de cola; sin acceso a tablas ni RPC humanas). Encolar exige worker vivo (latido < 2 min).
- **Riesgos y bloqueos:** worker de producción y su credencial dependen de infraestructura corporativa (R-05).
- **Costes autorizados:** ninguno.
- **Siguiente acción:** CI (GitHub Actions) con escaneo de secretos y dependencias; filtros de auditoría en UI; perfil/organización/roles; respaldo y restauración (bloqueado sin Supabase gestionado).

## Bloque 8 — Restricción de planes gratuitos, respaldo y recuperación
- **Requisitos afectados:** F01-14 (respaldo/restauración), F01-15 (gobernanza del repositorio), F01-16 (despliegue staging)
- **Estado:** IN_PROGRESS — simulacro DR VERIFIED en DEV; staging pendiente
- **Cambios y archivos:** `scripts/dr-drill.sh`; `.github/workflows/staging-backup.yml` (pg_dump diario cifrado con age, artefacto 30 días); `docs/operations/DISASTER_RECOVERY.md`; `docs/progress/RISK_REGISTER.md` (R-02 aceptado, R-08, R-09, R-10).
- **Comandos y resultados reales (2026-12-06):** `bash scripts/dr-drill.sh` PASS: 14 tablas con conteos idénticos, checksum de auditoría idéntico, RLS conservada (admin 51 filas, externo 0). Tiempos: respaldo 0,1 s, reconstrucción 9,1 s, restauración 0,1 s; volcado 61 KiB.
- **Pruebas:** T26 PARTIAL (DEV PASS; staging NOT_RUN).
- **Decisiones y desviaciones:** decisión del titular (2026-12-06): todo en planes gratuitos (GitHub Free, Supabase Free, Vercel Hobby). `main` sin protección (no disponible en GitHub Free para repos privados): nunca push directo, todo vía PR. Supabase Free no tiene respaldos automáticos ni PITR: se sustituye por respaldo propio cifrado, que además evita la pausa por inactividad.
- **Riesgos y bloqueos:** R-08 (Vercel Hobby prohíbe uso comercial: requiere decisión antes de producción), R-09, R-10; secretos `STAGING_DB_URL` y `BACKUP_AGE_RECIPIENT` pendientes; los workflows manuales/programados solo corren desde `main`.
- **Costes autorizados:** ninguno.
- **Siguiente acción:** filtros de auditoría en UI; `/settings/roles`, `/settings/organization`, `/profile`; T05 concurrente; T25/T29/T36/T40; versionar el prompt de aplicación; staging cuando el titular entregue los secretos.

## Bloque 9 — Cierre de la Fase 01 (G3 completo en DEV, informes G4/G5)
- **Requisitos afectados:** F01-07, F01-08, F01-10, F01-11, F01-14, F01-16, F01-17, F01-18
- **Estado:** VERIFIED en DEV; evaluación de la fase CONDITIONAL (limitada a DEV)
- **Cambios y archivos:** migración 0006 (feature_flags, `set_feature_flag`, `update_organization` con versión y auditoría); `/audit` con filtros, detalle y exportación; `/settings/organization`, `/settings/roles`, `/profile`; `server/features.ts` (módulo deshabilitado → 404 también por URL directa); `scripts/check-bundle-secrets.sh` y paso de CI; pruebas `security_0006`, `invitations-concurrency.test.ts`, `settings.spec.ts`; documentos de arquitectura, `SECRET_MANAGEMENT.md`, `PHASE_01_SECURITY_AUDIT.md`, `PHASE_01_ACCEPTANCE_REPORT.md`, `PHASE_01_COMPLETION_REPORT.md`.
- **Comandos y resultados reales (2026-12-06):** lint y typecheck OK · unit 12/12 · `test:security` PASS · `test:integration` PASS (17 pruebas de API, cola y concurrencia) · E2E 12/12 (escritorio + móvil) · `check:bundle` PASS · `dr-drill` PASS (15 tablas; primer intento FAIL por siembra de módulos, corregido) · `pnpm audit` sin vulnerabilidades conocidas.
- **Pruebas:** T05, T25, T29, T36 → PASS; T35 → FAIL (repositorio público); T32, T40 NOT_RUN; T01, T41, T48 BLOCKED.
- **Decisiones y desviaciones:** subrutas de proyecto y `/system/jobs` integradas; matriz de roles de solo lectura; módulos futuros no habilitables por restricción de base de datos.
- **Riesgos y bloqueos:** R-12 (repositorio público), R-11, R-08, R-09; hallazgos S-01 a S-05.
- **Costes autorizados:** ninguno (planes gratuitos).
- **Siguiente acción:** decisión sobre la visibilidad del repositorio; secretos de staging, migraciones, bootstrap y login real; restauración en staging; S-02 y S-03; revisión y aprobación humana (G5). No iniciar la Fase 02.

## Bloque 10 — Prompt versionado y endurecimiento (S-02, S-03)
- **Requisitos afectados:** F01-14, F01-18
- **Estado:** VERIFIED en DEV
- **Cambios y archivos:** `specs/01_APPLICATION_PROMPT_PHASE_01.md` (copia literal del prompt entregado con el SPEC; sha256 del cuerpo `07b3dfbe…05eb4b`); migración 0007 (límites persistentes por usuario en la base: aceptar invitación 10/15 min, invitar 30/h, crear proyecto 30/h, exportar auditoría 20/h, encolar 60/h; exceso → RATE_LIMITED, 429 y `security_events`); `server/http/csp.ts` y `proxy.ts` (CSP con nonce por solicitud y `strict-dynamic`, sin `unsafe-inline`); layout raíz siempre dinámico; pruebas `security_0007_rate_limits.sql` y E2E «S-03».
- **Comandos y resultados reales (2026-12-06):** lint y typecheck OK · `test:security` PASS · `test:integration` PASS (17) · E2E 13/13 sin violaciones de CSP · `dr-drill` PASS (el límite de creación redujo el set sintético a 26 proyectos).
- **Decisiones y desviaciones:** las RPC sensibles se movieron a `private.*_impl` y se envolvieron, sin copiar su lógica.
- **Riesgos y bloqueos:** S-01 (repositorio público), S-04, S-05.
- **Costes autorizados:** ninguno.
- **Siguiente acción:** staging y aprobación humana.
