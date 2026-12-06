# Arquitectura de auditoría — Fase 01

## Garantías
1. **Transaccional**: cada RPC que cambia datos llama a `private.audit` dentro de la misma transacción. Si la auditoría falla, la mutación se revierte (T18).
2. **Actor verificado**: el actor es `auth.uid()` y la fecha la asigna la base. El cliente no puede indicar ninguno de los dos (T12).
3. **Append-only**: los roles ordinarios no tienen INSERT, UPDATE, DELETE ni TRUNCATE, y un trigger bloquea UPDATE y DELETE incluso al propietario por vías ordinarias. No se afirma inmutabilidad absoluta frente a un superusuario de la base (T16, T17).
4. **Intentos fallidos**: `private.deny` escribe en `security_events` y responde con error sin abortar, así que el registro persiste aunque no haya mutación (T39).
5. **Alcance**: los eventos de nivel organización solo los ve quien tiene `audit.read` y alcance sobre toda la organización; los eventos de proyecto, quien tiene `audit.read` y acceso a ese proyecto. `security_events` exige ambos permisos de organización.

## Catálogo implementado
USER.INVITED / ACTIVATED / SUSPENDED / REVOKED / REACTIVATED · ROLE.ASSIGNED / REVOKED · ORGANIZATION.UPDATED · SETTINGS.UPDATED · PROJECT.CREATED / UPDATED / ARCHIVED / STATUS_CHANGED / MEMBER_ADDED / MEMBER_REMOVED · JOB.CREATED / STARTED / COMPLETED / FAILED / CANCELLED / RETRIED · AUDIT.EXPORTED · SECURITY.PERMISSION_DENIED (en `security_events`).

Pendiente: AUTH.LOGIN_SUCCESS, AUTH.LOGIN_DENIED y AUTH.LOGOUT no se registran en `audit_events`. Supabase Auth guarda su propio registro de auditoría de autenticación, pero la aplicación aún no lo replica.

## Consulta y exportación
- `/audit` permite filtrar por fecha (zona Bogotá), actor, proyecto y acción, y muestra el detalle antes/después y el request_id.
- La exportación usa `export_audit_events`, que exige `audit.export` y alcance, limita el rango (366 días y 5.000 filas), registra AUDIT.EXPORTED y neutraliza fórmulas en el CSV (T37).
- ORG_ADMIN no exporta auditoría (SPEC §9, decisión revisable). Exportan CHIEF_ARCHITECT y AUDITOR.

## Retención
Sin política aprobada por la empresa. Mientras tanto no se borra nada. Los respaldos diarios de staging se retienen 30 días.
