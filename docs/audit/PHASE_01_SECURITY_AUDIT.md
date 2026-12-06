# Auditoría de seguridad — Fase 01

Autoauditoría del agente sobre el commit `9aa34ef` (2026-12-06). No es una auditoría independiente ni certifica cumplimiento legal. Alcance: código, migraciones, configuración y workflows del repositorio. STAGING y PROD no se auditaron porque no están desplegados.

## Controles verificados (con evidencia en TEST_MATRIX.md)

| Amenaza (§14) | Control | Evidencia |
|---|---|---|
| Acceso externo | registro cerrado, invitación con hash, membresía activa | T02, T04, T05, T13 |
| Acceso cruzado | RLS en todas las tablas, FK compuestas, tenant inmutable | T09, T14, T15, T43, security_0001 |
| Escalada | RBAC en la base, RPC restringidas, último administrador, sin autoasignación | T11, T30, T31, T46 |
| Robo de secretos | clave secreta no usada por la app, gitleaks, escaneo del bundle, `.env*` ignorados | T29 |
| SQLi / XSS / CSRF | consultas parametrizadas (PostgREST/RPC), escape de React, Server Actions con verificación de origen de Next.js, CSP `frame-ancestors 'none'` | revisión de código; búsqueda de proyectos sanea `%,()*` |
| Manipulación de auditoría | auditoría transaccional, append-only, sin grants de escritura | T16, T17, T18, T44 |
| Fallo de worker | lease, fencing, idempotencia, límites | T21–T24 |
| Datos en logs | logger JSON con redacción de claves sensibles y JWT | tests/unit |
| Abuso | límites persistentes por usuario en la base (migración 0007) | security_0007 |
| Inyección de scripts | CSP con nonce y `strict-dynamic` | E2E S-03 |
| Caché | páginas dinámicas con `Cache-Control` private/no-store | T36 |
| Dependencias | lockfile congelado, acciones fijadas por SHA, `pnpm audit` | 0 vulnerabilidades conocidas (2026-12-06) |

## Hallazgos abiertos

| # | Severidad | Hallazgo | Recomendación |
|---|---|---|---|
| S-01 | Alta | El repositorio es **público** (T35 FAIL). No contiene secretos, pero expone arquitectura de seguridad, nombres del equipo y el modelo de permisos | Volver a privado (decisión del titular pendiente) |
| S-02 | Media → **Corregido** | No había límite de solicitudes propio (§14 «Abuso») | Migración 0007: límites persistentes por usuario dentro de la base, también para llamadas directas a la API (aceptar invitación 10/15 min, invitar 30/h, crear proyecto 30/h, exportar auditoría 20/h, encolar 60/h); el exceso responde 429 y queda en `security_events`. Prueba `security_0007` |
| S-03 | Media → **Corregido** | La CSP no restringía `script-src` ni `connect-src` | CSP con nonce por solicitud y `strict-dynamic` en `proxy.ts`; sin `unsafe-inline` ni `unsafe-eval` en producción; `connect-src` y `form-action` limitados al propio origen, Supabase y Google. E2E sin violaciones. Verificar de nuevo en staging con Google real |
| S-04 | Media | Google OAuth real, callback y cookies seguras sobre HTTPS sin probar (T01, T34) | Probar en staging antes de cualquier dato real |
| S-05 | Media | Administrador inicial y arquitecto con Gmail personal; la MFA depende de la cuenta de Google y la app no la verifica (R-11) | Exigir verificación en dos pasos y migrar a cuentas corporativas |
| S-06 | Baja | AUTH.LOGIN_SUCCESS/DENIED/LOGOUT no se replican en `audit_events` | Registrar en el callback y en el cierre de sesión |
| S-07 | Baja | `main` depende de la protección que exista según la visibilidad del repositorio (R-02) | Mantener la regla de solo PR y CI verde |
| S-08 | Informativa | HSTS no lo define la app; en dominios `*.vercel.app` lo aplica Vercel | Definir HSTS al usar dominio propio |

No hay hallazgos críticos abiertos en el código. S-01, S-04 y S-05 impiden un PASS de producción.
