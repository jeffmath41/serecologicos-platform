# ADR-002 — PostgreSQL / Supabase
- **Estado:** Propuesto (no aprobado). Aprobador: pendiente (Arquitecto Principal). Fecha de propuesta: 2026-12-06.

**Contexto.** Se requieren RLS, Auth con Google OAuth, Storage privado y migraciones SQL reproducibles.

**Alternativas.** (a) Supabase gestionado; (b) PostgreSQL autogestionado + Auth propio; (c) Firebase.

**Decisión.** (a) para STAGING/PROD (titular y plan pendientes). En DEV remoto se usa PostgreSQL 16 en Docker con un *shim* mínimo de los roles y del esquema `auth` de Supabase para pruebas de migraciones y RLS. Migraciones SQL versionadas en `supabase/migrations`.

**Consecuencias.** Las pruebas DEV no sustituyen la verificación contra Supabase real (pendiente, registrado).

**Riesgos.** Diferencias entre el shim y Supabase; coste y región no verificados.
