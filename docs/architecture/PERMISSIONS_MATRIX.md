# Matriz de permisos (Fase 01)

Fuente de verdad: `supabase/migrations/20261206000002_projects_audit_rls.sql` (tabla `role_permissions`). Roles globales; asignación por membresía. Sin permiso = denegado.

| Permiso | CHIEF_ARCHITECT | ORG_ADMIN | EXECUTIVE | PROJECT_MANAGER | AUDITOR | ENGINEER / FINANCE / PROCUREMENT / OPERATOR / VIEWER |
|---|---|---|---|---|---|---|
| organization.read | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| organization.update | ✓ | ✓ | | | | |
| organization.scope.all_projects | ✓ | ✓ | | | | |
| user.read | ✓ | ✓ | ✓ | ✓ | ✓ | |
| user.invite | ✓ | ✓ | | | | |
| user.suspend | ✓ | ✓ | | | | |
| role.assign | ✓ | ✓ | | | | |
| role.assign_privileged | | ✓ | | | | |
| project.read | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| project.create | ✓ | ✓ | ✓ | | | |
| project.update | ✓ | ✓ | ✓ | ✓ | | |
| project.archive | ✓ | ✓ | ✓ | | | |
| project.members.manage | ✓ | ✓ | ✓ | ✓ | | |
| audit.read | ✓ | ✓ | ✓ | ✓ | ✓ | |
| audit.export | ✓ | | | | ✓ | |
| job.read | ✓ | ✓ | ✓ | | ✓ | |
| job.retry / job.cancel | ✓ | ✓ | | | | |
| settings.read | ✓ | ✓ | ✓ | | | |
| settings.update | ✓ | ✓ | | | | |

## Reglas de alcance
- Permisos de proyecto exigen **asignación activa al proyecto** salvo que el rol tenga `organization.scope.all_projects` (solo CHIEF_ARCHITECT y ORG_ADMIN por defecto). Gerencia y auditoría necesitan asignación o una concesión explícita aprobada.
- Auditoría sin proyecto (usuarios, roles, organización) y `security_events`: requieren `audit.read` + alcance organizacional.
- Membresía suspendida/revocada u organización no activa ⇒ ningún permiso, aunque el token siga vigente (se evalúa en cada consulta).
- Nadie puede cambiar su propio estado ni asignarse roles. Roles privilegiados (CHIEF_ARCHITECT, ORG_ADMIN) solo con `role.assign_privileged`; CHIEF_ARCHITECT no lo tiene. Se protege el último ORG_ADMIN activo.
- No existen permisos de aprobación financiera ni de pagos en Fase 01. El agente de implementación no posee ningún rol.
- Decisión 2026-12-06 (revisable): se mantiene la matriz del SPEC §9; ORG_ADMIN lee la auditoría pero **no** la exporta. Exportan solo CHIEF_ARCHITECT y AUDITOR.
