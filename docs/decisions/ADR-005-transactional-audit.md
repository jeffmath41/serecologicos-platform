# ADR-005 — Auditoría transaccional append-only
- **Estado:** Propuesto (no aprobado). Aprobador: pendiente (Arquitecto Principal). Fecha de propuesta: 2026-12-06.

**Contexto.** Toda mutación empresarial debe dejar evidencia en la misma transacción.

**Decisión.** Mutaciones a través de funciones RPC que escriben el cambio y `audit_events` en la misma transacción, con actor derivado de `auth.uid()` y fecha asignada por la DB. Sin grants de INSERT/UPDATE/DELETE/TRUNCATE sobre `audit_events` para roles ordinarios. Intentos denegados en `security_events` fuera de la transacción revertida.

**Alternativas.** Triggers genéricos; auditoría en aplicación.

**Consecuencias.** No se afirma inmutabilidad frente a propietarios de la DB.

**Riesgos.** Escrituras directas que eludan las RPC; mitigado con grants restrictivos y pruebas T16–T18.
