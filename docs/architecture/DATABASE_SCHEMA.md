# Esquema de base de datos — Fase 01

Fuente de verdad: `supabase/migrations/` (0001 a 0007), que se aplican en orden sobre una base vacía. Este documento resume; ante diferencias manda la migración.

| Migración | Contenido |
|---|---|
| 0001 core_identity_and_rbac | organizations, organization_settings, profiles, organization_memberships, roles (10 globales), permissions (20), role_permissions, membership_roles; RLS activada y grants retirados |
| 0002 projects_audit_rls | projects, project_members, project_phases, invitations, audit_events, security_events; triggers append-only, inmutabilidad de tenant y alcance de gerente; helpers `private.has_permission`, `can_access_project`, `is_active_member`; políticas SELECT; RPC de proyectos, invitaciones, membresías y roles |
| 0003 bootstrap_and_permission_check | `public.check_permission`; `private.bootstrap_organization` (idempotente, se desactiva cuando existe un administrador, crea UBT-EL-TUNAL en borrador con 5 etapas `proposed_unvalidated`) |
| 0004 audit_export | `public.export_audit_events` (máximo 366 días y 5.000 filas; registra AUDIT.EXPORTED) |
| 0005 job_queue | jobs, job_attempts, worker_heartbeats, rol `sereco_worker`; `enqueue_job`, `cancel_job`, `retry_job`, `worker_status`; funciones privadas del worker |
| 0006 feature_flags_and_organization | feature_flags (11 claves; las futuras no se pueden habilitar), siembra por organización, `set_feature_flag`, `organizations.version`, `update_organization` |
| 0007 rate_limits | `private.rate_limit_counters` y `private.rate_limit_hit` (ventana fija por usuario); las RPC sensibles se movieron a `private.*_impl` y se envolvieron con el límite |

## Reglas transversales
- Toda tabla de `public` tiene RLS. Solo existen políticas SELECT; las escrituras pasan por RPC con `search_path=''`.
- Las FK compuestas `(organization_id, id)` impiden mezclar tenants, y `organization_id` no se puede cambiar.
- Concurrencia optimista con `version` en projects y organizations (VERSION_CONFLICT → 409).
- No hay borrado físico ordinario: archivado y estados.
- Valores desconocidos quedan en NULL y la interfaz los muestra como «Sin dato validado».
- Los tokens de invitación se guardan solo como hash SHA-256.

## Restauración
La siembra de módulos por organización se omite con `sereco.restoring=on`, para que una restauración de datos no duplique filas. Omitirla deja módulos sin fila, que equivale a deshabilitados, así que no amplía accesos. Ver `docs/operations/DISASTER_RECOVERY.md`.
