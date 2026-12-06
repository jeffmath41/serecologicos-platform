# SERECOLÓGICOS — Project Intelligence Platform

Plataforma privada para ver, controlar y auditar la gestión del proyecto industrial **UBT El Tunal** (Unidad de Biotransformación) de SERECOLÓGICOS.

> Estado: **Fase 01 en inicialización** (objetivo v0.1.0). Aún no hay aplicación ejecutable. Ver `docs/progress/IMPLEMENTATION_STATUS.md`.

## Especificación
- `specs/01_PLATFORM_FOUNDATION_CLOUD_V1.3.md` — SPEC 01 v1.3, Greenfield / Cloud-only (autoridad de alcance de Fase 01).
- MASTER SPEC: no existe aprobado; dependencia registrada.

## Arquitectura (propuesta, pendiente de ADR)
Monolito modular: navegador → Next.js (App Router, TypeScript estricto) → servicios de dominio/autorización → PostgreSQL/Supabase (Auth con Google OAuth, RLS). Auditoría transaccional en base de datos y cola PostgreSQL con ejecutor mínimo.

## Desarrollo
Exclusivamente en entorno remoto autorizado. Nada se instala ni se almacena en equipos personales. Las instrucciones de instalación y scripts se añadirán con el scaffold (puerta G1).

## Documentación
`docs/architecture`, `docs/decisions` (ADR), `docs/operations`, `docs/audit`, `docs/progress`.

Software propietario de SERECOLÓGICOS. Sin licencia open source.
