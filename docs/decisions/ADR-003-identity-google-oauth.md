# ADR-003 — Identidad con Google OAuth vía Supabase Auth
- **Estado:** Propuesto (no aprobado). Aprobador: pendiente (Arquitecto Principal). Fecha de propuesta: 2026-12-06.

**Contexto.** Acceso solo para personas invitadas; sin registro público.

**Decisión.** Supabase Auth con proveedor Google (PKCE, `@supabase/ssr`, cookies seguras). La identidad autenticada no otorga acceso: se exige invitación aceptada y membresía activa, revalidada en servidor en cada acceso sensible. Sin scopes de Drive.

**Alternativas.** NextAuth/Auth.js; Google Identity directo.

**Consecuencias.** Depende de proyecto Google Cloud/OAuth corporativo (pendiente). Hasta entonces, pruebas de dominio con identidades sintéticas en DEV, sin presentarlas como validación OAuth.

**Riesgos.** Redirecciones abiertas, identidades sin invitación; mitigados con lista de redirecciones y verificación de membresía.
