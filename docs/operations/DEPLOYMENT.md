# Despliegue — STAGING (Fase 01)

Producción **no autorizada**. Nada se despliega a PROD en esta fase.

## Piezas configuradas por el titular (declaradas el 2026-12-06, verificación parcial)
| Pieza | Estado verificado desde el entorno del agente |
|---|---|
| Protección de `main` | **No activa**: GitHub responde «Upgrade to GitHub Pro or make this repository public» (repo privado en plan Free). |
| Entorno GitHub `staging` y sus secretos | No verificable desde aquí (API bloqueada por el proxy de la sesión). Declarados: `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY`. |
| Supabase `serecologicos-staging` + Google OAuth | Declarado; URL no compartida con el agente → no comprobado. |
| Vercel (root `apps/web`, sin desplegar) | Declarado; sin checks ni comentarios de Vercel en la PR → integración Git no comprobada. |

## Pasos pendientes para STAGING
1. **Migraciones**: añadir el secreto de entorno `STAGING_DB_URL` (cadena de conexión Postgres del proyecto staging) y ejecutar manualmente el workflow *Staging migrations* escribiendo `STAGING`. Comprueba que la URL de base de datos corresponde al proyecto staging antes de aplicar.
2. **Variables en Vercel** (Preview/Staging, no en GitHub): `APP_ENV=staging`, `NEXT_PUBLIC_APP_URL=<URL de Vercel>`, `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `LOG_LEVEL=info`. **No** configurar `SUPABASE_SECRET_KEY` en Vercel: la aplicación no la usa.
3. **Supabase Auth (staging)**: Site URL = URL de Vercel; Redirect URLs = `<URL de Vercel>/auth/callback`; desactivar registro por correo/contraseña (solo Google). Google Cloud: URI de redirección autorizada `https://<ref>.supabase.co/auth/v1/callback`.
4. **Bootstrap**: con el correo corporativo del administrador inicial confirmado, ejecutar `SELECT private.bootstrap_organization('<correo>');` en el SQL editor de staging y entregar el código por canal seguro.
5. **Prueba OAuth real (T01, T34)**: iniciar sesión con Google, aceptar la invitación en `/invitations/accept`, editar UBT y verificar auditoría; probar un usuario sin invitación (debe ver «Acceso no autorizado»).

## Recomendaciones de mínimo privilegio
- Retirar `SUPABASE_SECRET_KEY` de GitHub si ningún workflow lo necesita (hoy ninguno lo usa).
- El acceso de desarrollo con contraseña solo existe con `APP_ENV=development` y Supabase en loopback: en staging no aparece.
