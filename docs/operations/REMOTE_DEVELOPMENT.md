# Desarrollo remoto (DEV)

## Entorno autorizado
Sesión remota de Claude Code en la nube, aceptada por Jeff Math como entorno DEV el 2026-12-06. VM Ubuntu 24.04 **efímera**: el estado persistente vive solo en GitHub. Nada se instala ni se guarda en equipos personales.

## Versiones verificadas (2026-12-06, registro npm)
| Herramienta | Versión fijada | Nota |
|---|---|---|
| Node | 22.23.5 (entorno) | `engines >=22.12`. Node 26 es la LTS activa; evaluar migración antes de PROD |
| pnpm | 10.28.0 (`packageManager`) | pnpm 12 existe; no se instala globalmente sin necesidad |
| Next.js | 16.5.0 | requiere Node >=20.9 |
| React / React DOM | 19.3.1 | |
| TypeScript | 6.0.3 | 7.0.2 existe, pero `eslint-config-next@16.5.0` exige `<6.1.0` |
| Zod | 4.6.7 | |
| Vitest | 5.1.2 | |
| PostgreSQL DEV | `postgres:16` (Docker) | con shim de Supabase (ADR-002) |

## Comandos
```
pnpm install --frozen-lockfile
pnpm lint && pnpm typecheck && pnpm test
pnpm test:integration   # recrea DB DEV en Docker y ejecuta pruebas SQL
pnpm test:security
pnpm build
```
`pnpm test:e2e` sale con NOT_RUN hasta G3 (no se marca como aprobado).

Si el daemon de Docker no está activo en la VM: `sudo dockerd &`.
