# ADR-001 — Monolito modular
- **Estado:** Propuesto (no aprobado). Aprobador: pendiente (Arquitecto Principal). Fecha de propuesta: 2026-12-06.

**Contexto.** Fase 01 necesita identidad, RBAC, proyectos, auditoría y cola con un equipo pequeño y sin necesidad demostrada de escalado independiente.

**Alternativas.** (a) Microservicios; (b) monolito modular Next.js + workers separados; (c) backend FastAPI + SPA.

**Decisión.** (b). Una app Next.js (App Router) con capas UI / dominio / persistencia separadas, y un proceso worker independiente para la cola. Workspace pnpm con `apps/web`, `services/workers` y paquetes solo cuando tengan código real compartido.

**Consecuencias.** Despliegue simple; límites de módulo impuestos por convención y revisión. Servicios Python/FastAPI solo con ADR posterior.

**Riesgos.** Acoplamiento entre módulos si no se respetan las capas.
