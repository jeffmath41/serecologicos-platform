# Gestión de secretos — Fase 01

| Secreto | Dónde vive | Quién lo usa | Notas |
|---|---|---|---|
| NEXT_PUBLIC_SUPABASE_URL, NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY | Vercel (variables del proyecto) y entorno `staging` de GitHub | navegador y servidor web | públicos por diseño; la seguridad la da RLS |
| STAGING_DB_URL | entorno `staging` de GitHub | workflows de migración y respaldo | cadena del Session pooler; nunca en Vercel |
| BACKUP_AGE_RECIPIENT | entorno `staging` de GitHub | workflow de respaldo | clave **pública** age; la privada la custodia el titular fuera de GitHub |
| SUPABASE_SECRET_KEY | ninguno | nadie | la aplicación no la usa; se pidió retirarla de GitHub |
| Credenciales de Google OAuth | configuración de Auth en Supabase | Supabase Auth | nunca en el repositorio ni en Vercel |
| Claves de Supabase local | generadas por `supabase start` en la sesión DEV | pruebas DEV | efímeras; `apps/web/.env.local` ignorado por git |

Reglas:
- Ningún secreto en commits, `NEXT_PUBLIC_*`, logs, informes ni chats. CI corre gitleaks y `pnpm check:bundle` (T29).
- Los logs JSON redactan tokens, contraseñas, cookies y cabeceras de autorización (`server/http/logger.ts`).
- Rotación: si un secreto se expone, rotarlo en su origen (Supabase o Google), actualizar el gestor y registrar el incidente. No hay rotación periódica automatizada en planes gratuitos.
- Los workflows con secretos (`staging-*.yml`) solo se ejecutan manualmente o por cron desde `main`. Nunca desde PR de forks.
