# SERECOLÓGICOS — Fase 01 · Matriz de trazabilidad

Estados: TODO / IN_PROGRESS / BLOCKED / VERIFIED / APPROVED. VERIFIED significa que hay pruebas que pasaron en DEV; ningún requisito está APPROVED (requiere aprobación humana, G5). Actualizado al cierre: 2026-12-06.

| ID | Tarea | Archivos / artefactos principales | Pruebas | Estado | Responsable | Bloqueo / siguiente acción |
|---|---|---|---|---|---|---|
| F01-01 | Repo, main, rama feature, protecciones | `docs/audit/PHASE_01_REPOSITORY_INITIALIZATION.md`, docs base | T35 | BLOCKED | Jeff Math | Repositorio público (R-12) y cuenta personal (R-01) |
| F01-02 | Estructura, ADR, lockfile | `apps/web`, `services/workers`, `docs/decisions/` | T28 | VERIFIED | Agente | ADR pendientes de aprobación |
| F01-03 | Entornos DEV/STAGING/PROD | `.env.example`, `docs/operations/DEPLOYMENT.md` | T40 | BLOCKED | Jeff Math | Secretos de staging y migraciones; PROD sin hosting comercial (R-08) |
| F01-04 | Migraciones reproducibles | `supabase/migrations/` 0001–0006 | T14, T15 | VERIFIED | Agente | Aplicar en staging |
| F01-05 | Google OAuth + callback | `app/login`, `app/auth/callback`, `server/session.ts` | T01, T34 | BLOCKED | Jeff Math | Staging desplegado y redirect en Supabase |
| F01-06 | Invitaciones y ciclo de vida de usuarios | RPC de invitaciones y membresías, `/settings/users` | T03, T04, T05, T30, T31 | VERIFIED | Agente | — |
| F01-07 | RBAC + RLS + CHIEF_ARCHITECT | migraciones 0001–0002, `PERMISSIONS_MATRIX.md`, `/settings/roles` | T09–T12, T14, T42–T47 | VERIFIED | Agente | T41 y T48 requieren identidad real |
| F01-08 | Organizaciones y aislamiento | FK compuestas, `/settings/organization` | T09, T15, T43 | VERIFIED | Agente | — |
| F01-09 | Proyectos sin borrado físico | RPC de proyectos, `/projects` | T06, T07, T08, T10, T33 | VERIFIED | Agente | Edición de etapas desde la UI pendiente |
| F01-10 | Interfaz responsive y accesible | rutas de §10 (con desviaciones documentadas) | T27 | VERIFIED | Agente | Auditoría de accesibilidad completa |
| F01-11 | Auditoría transaccional | `AUDIT_ARCHITECTURE.md`, `/audit` | T16, T17, T18, T37, T39, T44, T45 | VERIFIED | Agente | Eventos AUTH.* (S-06) |
| F01-12 | Cola + worker de prueba | `services/workers`, migración 0005 | T19–T24, T38 | VERIFIED | Agente | Worker de producción no autorizado |
| F01-13 | Salud, logs, estado | `/api/health/*`, `/system`, logger | T38 | IN_PROGRESS | Agente | Sin `/api/system/status` ni alertas (plan gratuito) |
| F01-14 | Amenazas y controles | `PHASE_01_SECURITY_AUDIT.md`, `proxy.ts` (CSP con nonce), migración 0007 (límites), flags | T25, T29, T36, security_0007 | VERIFIED | Agente | Repetir CSP y límites en staging |
| F01-15 | CI/CD y PR revisada | `.github/workflows/` (SHA fijados) | T28, T29 | VERIFIED | Agente | Revisión humana del PR |
| F01-16 | Respaldo y restauración | `DISASTER_RECOVERY.md`, `scripts/dr-drill.sh`, `staging-backup.yml` | T26 | IN_PROGRESS | Jeff Math | Secretos de respaldo y restauración en staging |
| F01-17 | Matriz de pruebas | `TEST_MATRIX.md` | T01–T48 | VERIFIED | Agente | — |
| F01-18 | Documentación y transferencia | docs/architecture, operations, audit, progress | — | IN_PROGRESS | Jeff Math | Expediente Drive en pausa; prompt versionado en `specs/01_APPLICATION_PROMPT_PHASE_01.md` |

Resumen: 12 VERIFIED · 3 IN_PROGRESS · 3 BLOCKED · 0 APPROVED.

## Decisiones pendientes
Visibilidad del repositorio · hosting comercial para PROD · retención de auditoría · cuentas corporativas · expediente Drive · aprobación de ADR · exportación de auditoría por ORG_ADMIN.
