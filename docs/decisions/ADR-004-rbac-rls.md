# ADR-004 — RBAC en servidor + RLS en base de datos
- **Estado:** Propuesto (no aprobado). Aprobador: pendiente (Arquitecto Principal). Fecha de propuesta: 2026-12-06.

**Contexto.** Aislamiento multiempresa y por proyecto; rol CHIEF_ARCHITECT con alcance organizacional explícito.

**Decisión.** Catálogo global de permisos granulares; roles por organización; `requirePermission(context, permission)` en servidor y funciones `private.*` (SECURITY DEFINER, `search_path` fijo, EXECUTE restringido) evaluadas por políticas RLS. Permiso explícito `organization.scope.all_projects` en lugar de bypass. DELETE denegado por defecto. FK compuestas `(organization_id, id)`.

**Consecuencias.** Doble control (servidor y DB); más pruebas, menos riesgo de fuga.

**Riesgos.** Recursión de políticas y escalada vía RPC; se cubren con pruebas T09–T17, T42–T47.
