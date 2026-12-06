# SERECOLÓGICOS — Fase 01 · Matriz de trazabilidad (Etapa B, borrador)

Estados: TODO / IN_PROGRESS / BLOCKED / VERIFIED / APPROVED. Progreso técnico separado de aprobación humana. Nada está VERIFIED todavía.

## Requisitos

| ID | Tarea | Depende de | Archivos / artefactos principales | Pruebas | Riesgo | Estado | Bloqueo / siguiente acción |
|---|---|---|---|---|---|---|---|
| F01-01 | Crear repo privado, main, rama feature, protecciones | G0 | `docs/audit/PHASE_01_REPOSITORY_INITIALIZATION.md`, README, CLAUDE, SECURITY, ROADMAP, CHANGELOG, .gitignore, .env.example, specs/ | T35 | Repo en cuenta personal | BLOCKED | Titular y autorización de creación |
| F01-02 | Estructura, ADR-001..006, lockfile | F01-01 o DEV aislado | `apps/web`, `packages/*` (solo con código real), `docs/decisions/` | T28 | Sobre-ingeniería monorepo | TODO | Verificar versiones oficiales Next.js/React/Node/pnpm al iniciar |
| F01-03 | Entornos DEV/STAGING/PROD | Entorno autorizado, titulares Supabase/Vercel | `.env.example`, validación de env, `docs/operations/` | T40 | Credenciales cruzadas | BLOCKED | Entorno y titulares de infraestructura |
| F01-04 | Migraciones SQL reproducibles | F01-02, DB DEV (Docker) | `supabase/migrations/`, `supabase/tests/` | T14, T15 | Migraciones no reproducibles | TODO | — |
| F01-05 | Google OAuth + callback seguro | Proyecto Google Cloud, Supabase | `apps/web/src/app/(auth)`, `server/auth` | T01, T02, T34 | OAuth real no disponible | BLOCKED | Proyecto GCP/OAuth corporativo |
| F01-06 | Invitaciones, activación, suspensión, revocación | F01-04, F01-05 | `features/users`, RPC de invitación | T03, T04, T05, T30, T31 | Reuso de invitación | TODO | — |
| F01-07 | RBAC + RLS + CHIEF_ARCHITECT | F01-04 | `packages/permissions`, políticas RLS, `PERMISSIONS_MATRIX.md` | T09–T12, T14, T32, T42–T47 | Escalada, recursión de políticas | TODO | Identidad verificada del arquitecto para T41/T48 |
| F01-08 | Organizaciones y aislamiento multiempresa | F01-04 | `organizations`, FK compuestas | T09, T15, T43 | Fuga entre tenants | TODO | — |
| F01-09 | CRUD de proyectos sin borrado físico | F01-07, F01-11 | `features/projects` | T06, T07, T08, T10, T33 | Mutación sin auditoría | TODO | Auditoría antes de mutaciones |
| F01-10 | Interfaz responsive y accesible | F01-09 | rutas de §10 | T27 | Botones inertes / métricas falsas | TODO | — |
| F01-11 | Auditoría transaccional append-only | F01-04 | `packages/audit`, RPC/trigger, `/audit` | T16, T17, T18, T37, T39, T44, T45 | Fabricación de eventos | TODO | — |
| F01-12 | Cola PostgreSQL + worker de prueba | F01-04 | `services/workers`, `jobs`, `job_attempts` | T19–T24, T38 | Worker antiguo sobrescribe | TODO | — |
| F01-13 | Salud, logs, estado | F01-02 | `/api/health/*`, `/api/system/status` | T38 | Estado "sano" sin comprobación | TODO | — |
| F01-14 | Modelo de amenazas y controles | todos | `PHASE_01_SECURITY_AUDIT.md`, cabeceras, rate limit | T29, T36 | Secretos en bundle | TODO | — |
| F01-15 | CI/CD y PR revisada | F01-01 | `.github/workflows/` (acciones fijadas por SHA) | T28, T29 | Secretos en PR no confiable | BLOCKED | Repo corporativo |
| F01-16 | Respaldo y restauración | STAGING | `DISASTER_RECOVERY.md` | T26 | Plan sin respaldo real | BLOCKED | Plan Supabase y presupuesto |
| F01-17 | Matriz de pruebas | todos | `docs/progress/TEST_MATRIX.md` | T01–T48 | Mocks presentados como PASS | TODO | — |
| F01-18 | Documentación y transferencia | todos | docs/architecture, operations, audit, progress | — | Docs desactualizadas | TODO | Publicación en Drive bloqueada |

## Pruebas (todas NOT_RUN)

| Grupo | IDs | Requiere infraestructura externa |
|---|---|---|
| Identidad / OAuth | T01, T02, T34, T41 | Sí (Google OAuth real) |
| Sesiones / invitaciones | T03, T04, T05, T30, T31, T47 | No (DEV con identidades sintéticas; OAuth real después) |
| Aislamiento / RLS / escalada | T09–T17, T32, T42–T46 | No (DB DEV) |
| Proyectos / concurrencia | T06, T07, T08, T33 | No |
| Auditoría | T18, T37, T39 | No |
| Cola / worker | T19–T24, T38 | No |
| UI / build / secretos | T25, T27, T28, T29, T36 | No |
| Respaldo / entornos | T26, T40 | Sí (STAGING) |
| Gobierno / accesos | T35, T48 | Sí (titulares corporativos) |

## Orden de implementación propuesto
1. G0: confirmaciones de titular, Drive y entorno.
2. Repo + docs base (F01-01, F01-18 parcial).
3. Scaffold + ADR + versiones verificadas (F01-02) → G1.
4. Migraciones núcleo: organizaciones, membresías, roles, permisos, auditoría (F01-04, F01-08, F01-11).
5. RLS + `requirePermission` + pruebas de aislamiento (F01-07) → G2.
6. Primer flujo vertical: login (sintético en DEV, OAuth real pendiente) → UBT → edición auditada → consulta de auditoría → acceso denegado.
7. Proyectos/miembros, UI, cola, observabilidad, CI/CD → G3.
8. STAGING, respaldo y restauración → G4. Autoauditoría y entrega → G5.

## Decisiones pendientes
Titular GitHub · autorización de creación · carpeta Drive · entorno autorizado · dominio corporativo · administrador inicial · correo de Giovanny Guevara · titulares Supabase/Vercel/GCP · región de datos · presupuesto · retención de auditoría · responsable de aceptación · política MFA · plan de respaldo · canal de invitaciones.
