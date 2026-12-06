# Arquitectura del sistema — Fase 01

Estado: implementado en DEV y verificado con pruebas; STAGING y PROD sin desplegar. Las decisiones están en ADR-001 a ADR-006 (propuestas, pendientes de aprobación).

## Vista general

```
Navegador ──HTTPS──▶ apps/web (Next.js 16, App Router, Server Components y Server Actions)
                       │  proxy.ts: refresca la sesión y exige login fuera de rutas públicas
                       │  server/: identidad, permisos, errores, logs con redacción
                       ▼  clave publicable + cookie de sesión del usuario (nunca la clave secreta)
                    Supabase (Postgres 17 + Auth + PostgREST)
                       │  RLS deny-by-default en todas las tablas públicas
                       │  Mutaciones solo por RPC SECURITY DEFINER con auditoría en la misma transacción
                       ▼
                    services/workers (Node 22) ── rol sereco_worker: solo funciones de la cola
```

- **Monolito modular** (ADR-001): una aplicación web y un worker. No hay paquetes en `packages/` porque todavía no hay código compartido real; el SPEC permite justificar la estructura efectiva.
- **Identidad**: Supabase Auth con Google OAuth (ADR-003). Registro público deshabilitado; el acceso exige invitación y membresía activa.
- **Autorización**: catálogo RBAC en la base y verificación en servidor con `check_permission` (ADR-004). La interfaz oculta lo que no se puede hacer, pero la base vuelve a decidir.
- **Auditoría**: `audit_events` append-only para roles ordinarios; los intentos denegados van a `security_events` (ADR-005).
- **Cola**: tablas `jobs` y `job_attempts` con lease y fencing (ADR-006). El worker queda deshabilitado por defecto.
- **Abuso y scripts**: límites de solicitudes por usuario dentro de la base (migración 0007) y CSP con nonce por solicitud en `proxy.ts`.
- **Módulos**: `feature_flags` por organización. Los módulos futuros no se pueden habilitar en la Fase 01, y los flags no reemplazan permisos.

## Rutas

| Ruta | Función | Permiso |
|---|---|---|
| /login, /auth/callback, /access-denied, /invitations/accept | identidad e invitaciones | público / sesión |
| /dashboard | organización, proyectos visibles, actividad | membresía |
| /projects, /projects/new, /projects/[id] | listado, creación, ficha, etapas, edición, estado, miembros, archivado, historial | project.* |
| /audit | filtros por fecha, actor, proyecto y acción; detalle antes/después; exportación CSV | audit.read / audit.export |
| /settings/users | usuarios, invitaciones, estados y roles | user.*, role.assign |
| /settings/roles | matriz de roles y permisos (solo lectura) | user.read |
| /settings/organization | datos de la organización y módulos | organization.*, settings.update |
| /profile | perfil propio y membresías | sesión |
| /system | estado del worker y de la cola | job.read |
| /api/health/live, /api/health/ready | salud mínima, sin detalles sensibles | público |
| /api/v1/me, /api/v1/audit/export | identidad y exportación | sesión / audit.export |

Desviaciones respecto a §10 del SPEC: las subrutas `/projects/[id]/members`, `/activity` y `/settings` están integradas en `/projects/[id]`; `/system/jobs` está integrada en `/system`; `/api/system/status` no existe y su función la cubre `/system`.

## Integraciones futuras (no implementadas)
Drive, conocimiento, agentes, finanzas, cronograma, informes, gemelo digital y control industrial existen solo como flags deshabilitados. No hay scopes OAuth adicionales ni librerías de IA.
