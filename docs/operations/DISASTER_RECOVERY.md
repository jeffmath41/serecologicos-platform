# Respaldo y recuperación (F01-16)

Restricción del titular (2026-12-06): **solo planes gratuitos** (Supabase Free, Vercel Hobby, GitHub Free).

## Qué ofrece y qué no el plan gratuito
| Necesidad | Supabase Free | Mitigación gratuita |
|---|---|---|
| Copias automáticas | **No incluidas** (solo en Pro o superior) | Workflow *Staging backup*: `pg_dump` diario cifrado con `age`, artefacto privado de GitHub, retención 30 días |
| Recuperación a un punto en el tiempo (PITR) | No disponible | No hay; RPO real = 24 h (frecuencia del dump) |
| Proyecto siempre activo | Se **pausa tras 7 días** de baja actividad (restaurable 90 días) | La conexión diaria del backup cuenta como actividad |
| Storage (archivos) | Sin copia automática | Fase 01 no guarda archivos; cuando existan, copiar objetos por separado |

## Objetivos propuestos vs. alcanzables
| Objetivo SPEC | Alcanzable en gratuito | Estado |
|---|---|---|
| RPO 24 h | Sí, si el workflow diario corre | Pendiente: requiere `STAGING_DB_URL` y `BACKUP_AGE_RECIPIENT` y estar en `main` |
| RTO 4 h | Probable (restauración medida en segundos con datos de prueba) | Medido solo en DEV local |
| Copias cifradas, retención 30 días | Sí (age + artefactos 30 días) | Configurado, sin ejecutar |

## Procedimiento de restauración
1. Descargar el artefacto `staging-backup` y verificar `sha256sum -c`.
2. Descifrar fuera de GitHub con la clave privada `age` custodiada por el titular: `age -d -i clave.txt archivo.sql.gz.age | gunzip > dump.sql`.
3. Restaurar en un entorno **aislado** (nunca sobre producción): crear base vacía aplicando las migraciones versionadas o restaurar el dump completo. Cargar los datos con `PGOPTIONS='-c sereco.restoring=on'`, para que el trigger que siembra los módulos de cada organización no duplique filas que ya trae el respaldo.
4. Verificar: conteos por tabla, checksum de `audit_events`, RLS activa en todas las tablas, un usuario sin membresía no ve datos, un administrador restaurado sí.
5. Medir tiempos y pérdida real; registrar en `docs/audit/`.

La identidad (Auth) se recupera con `auth.users` y `auth.identities`; las sesiones activas no se restauran (los usuarios vuelven a iniciar sesión). Secretos y claves no están en el dump.

## Simulacro DEV (T26, 2026-12-06)
`bash scripts/dr-drill.sh` sobre Supabase local (Postgres 17), con datos sintéticos en 15 tablas: 26 proyectos (por debajo del límite de creación por usuario de la migración 0007) y sus eventos de auditoría.
Resultado (repetido tras las migraciones 0006 y 0007): conteos idénticos en 15 tablas, checksum de auditoría idéntico, RLS activa en todas las tablas; tras restaurar, el administrador ve 26 proyectos y un usuario ajeno 0. Tiempos: backup 0,2 s; reconstrucción desde migraciones 9,2 s; restauración 0,1 s; dump 41 KiB. El primer intento tras añadir la migración 0006 falló (filas de módulos duplicadas por el trigger de siembra) y se corrigió con `sereco.restoring`.
**Limitación**: datos sintéticos y volumen pequeño; no prueba staging real ni Storage. T26 en staging queda pendiente.

## Responsables
Titular: custodia de la clave privada `age` y ejecución de restauraciones. Agente: scripts, workflows y documentación. Sin destinatarios de alertas configurados (plan gratuito, sin servicio de alertas aprobado).
