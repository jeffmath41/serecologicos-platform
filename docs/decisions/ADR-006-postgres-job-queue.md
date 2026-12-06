# ADR-006 — Cola persistente en PostgreSQL
- **Estado:** Propuesto (no aprobado). Aprobador: pendiente (Arquitecto Principal). Fecha de propuesta: 2026-12-06.

**Contexto.** Trabajos de sistema con reintentos y recuperación, sin infraestructura de mensajería adicional.

**Decisión.** Tablas `jobs`/`job_attempts`; reclamación con `FOR UPDATE SKIP LOCKED`, lease + fencing token, heartbeat, backoff exponencial con jitter, semántica al menos una vez. Solo tipos `system.*` de prueba. Worker en DEV remoto; en PROD «worker no habilitado» hasta autorización.

**Alternativas.** pg-boss, Graphile Worker, colas gestionadas.

**Consecuencias.** Implementación propia pequeña y probada (T19–T24, T38).

**Riesgos.** Errores de concurrencia; mitigados con pruebas de dos workers y lease vencido.
