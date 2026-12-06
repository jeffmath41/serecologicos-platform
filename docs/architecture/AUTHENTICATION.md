# Autenticación y sesiones — Fase 01

- **Proveedor**: Supabase Auth con Google OAuth (PKCE). En DEV local existe un acceso con identidades sintéticas. Solo se activa con `APP_ENV=development` y Supabase en loopback; en cualquier otro entorno el código lo rechaza.
- **Registro**: `enable_signup=false`. Un usuario autenticado sin membresía activa va a `/access-denied`.
- **Alta**: un administrador crea una invitación con un rol. El código (64 caracteres hexadecimales) se muestra una sola vez y en la base solo queda su hash. El invitado inicia sesión con el mismo correo y acepta. La aceptación es atómica: si hay dos aceptaciones simultáneas, gana una (T05).
- **Primer administrador**: `private.bootstrap_organization`, ejecutado por el titular en el SQL Editor (procedimiento en `docs/operations/USER_ADMINISTRATION.md`).
- **Sesión**: cookies httpOnly gestionadas por `@supabase/ssr`. `proxy.ts` refresca la sesión, y el servidor valida con `auth.getUser()` (verificación contra Auth, no solo lectura de cookie).
- **Suspensión y revocación**: tienen efecto inmediato en la base. Una sesión abierta pierde acceso aunque su JWT siga vigente, porque cada consulta evalúa la membresía (T03, T47).
- **Redirecciones**: `next` solo acepta rutas relativas internas (T34 parcial). En Supabase, la lista de URLs de redirección debe contener solo `<dominio>/auth/callback`.
- **MFA**: la Fase 01 delega la verificación en dos pasos en la cuenta de Google. La aplicación no la verifica; queda como limitación (R-11).
- **Clave secreta**: la aplicación no la usa. Solo la usan scripts de prueba en DEV local contra la instancia efímera.
