# Matriz de pruebas — Fase 01

Entorno: DEV remoto (PostgreSQL 16 en Docker + shim Supabase). Identidades sintéticas. Las pruebas de dominio **no** sustituyen la validación con Supabase/OAuth reales.
Commit: ver historial de `feature/phase-01-foundation` (bloque G2). Suite: `pnpm test:security` → `supabase/tests/security_0002_g2_authorization.sql`.

| ID | Caso | Estado | Evidencia / nota |
|---|---|---|---|
| T01 | Usuario autorizado OAuth | NOT_RUN | Flujo de dominio (aceptar invitación con email verificado) PASS en DEV; OAuth real bloqueado |
| T02 | Sin invitación | PASS (DB) | identidad sin membresía no ve organización ni proyectos |
| T03 | Suspendido con token previo | PASS (DB) | membresía suspendida ⇒ 0 filas y escritura NOT_FOUND |
| T04 | Invitación caducada | PASS (DB) | INVITATION_EXPIRED |
| T05 | Invitación reutilizada/concurrente | PARTIAL | reuso secuencial rechazado; concurrencia real (dos sesiones) pendiente; usa `FOR UPDATE` |
| T06 | Crear proyecto | PASS (DB) | persistencia + PROJECT.CREATED |
| T07 | Editar proyecto | PASS (DB) | validación, versión y auditoría |
| T08 | Archivar proyecto | PASS (DB) | historial conservado, proyecto legible, inmutable |
| T09 | Acceso entre organizaciones | PASS (DB) | lectura, escritura, creación, suspensión y perfiles |
| T10 | Proyecto no asignado | PASS (DB) | |
| T11 | Escalada de roles | PASS (DB) | autoescalada y asignación privilegiada denegadas |
| T12 | Actor manipulado | PASS (DB) | las RPC no aceptan actor; actor = `auth.uid()` |
| T13 | API sin sesión | PASS (DB) | anon sin EXECUTE ni SELECT; API HTTP pendiente |
| T14 | Consulta directa | PASS (DB) | UPDATE directo denegado; RLS filtra SELECT. Supabase real pendiente |
| T15 | Cambio ilícito de organización/FK | PASS (DB) | FK compuestas, campo no permitido, organization_id inmutable |
| T16 | Modificar auditoría | PASS (DB) | sin grants; trigger append-only incluso para owner (no se afirma inmutabilidad absoluta) |
| T17 | Eliminar/fabricar auditoría | PASS (DB) | INSERT/DELETE y `private.audit` denegados |
| T18 | Fallo de auditoría obligatoria | PASS (DB) | fallo simulado revierte la mutación |
| T30 | Alta admin no autorizada | PASS (DB) | |
| T31 | Retirar último administrador | PASS (DB) | autorretiro denegado; contador de admins activo |
| T33 | Edición concurrente | PASS (DB) | VERSION_CONFLICT |
| T39 | Intento fallido registrado | PASS (DB) | `security_events` persiste aunque no haya mutación |
| T42 | Arquitecto sin asignación individual | PASS (DB) | |
| T43 | Arquitecto en otra organización | PASS (DB) | |
| T44 | Arquitecto modifica auditoría | PASS (DB) | |
| T45 | Arquitecto exporta auditoría | PARTIAL | lectura y permiso PASS; exportación CSV pendiente (UI/API) |
| T46 | Arquitecto autoasigna roles / aprueba pagos | PASS (DB) | no existen permisos de aprobación |
| T47 | Arquitecto suspendido | PASS (DB) | |
| T19–T29, T32, T34–T38, T40, T41, T48 | — | NOT_RUN | bloques posteriores o infraestructura externa |

Comprobación de sensibilidad: se alteraron expectativas y se añadió una política permisiva de prueba; la suite falló en ambos casos (2026-12-06).
