# Fase 01 — Registro de inicialización del repositorio (F01-01)

Fecha: 2026-12-06 (UTC). Ejecutor: agente Claude Code en sesión remota.

## Hechos verificados
| Campo | Valor |
|---|---|
| URL | https://github.com/jeffmath41/serecologicos-platform |
| Titular | `jeffmath41` (cuenta GitHub de tipo **User**, personal) |
| Visibilidad | Privado (verificado en la respuesta de creación de la API) |
| Rama por defecto | `main` |
| Rama de trabajo | `feature/phase-01-foundation` |
| SPEC | `specs/01_PLATFORM_FOUNDATION_CLOUD_V1.3.md`, SHA-256 `0fecce1464bf191aa3e95170d39b7d2b234510f9edb6a64bf7d8e0b92b5c97f9` |
| Primer commit | `2748dcd` `chore: initialize SERECOLOGICOS platform` (en `main`) |

## Autorizaciones registradas
- **Titular**: designado expresamente por Jeff Math en el hilo del proyecto el 2026-12-06 («en jeffmath41»), tras preguntarle por titular y autorización de creación.
- **Desviación del SPEC**: el SPEC exige titular corporativo. `jeffmath41` es una cuenta personal designada por el interlocutor. Se registra como **riesgo de propiedad (R-01)**. Mitigación propuesta: transferir el repositorio a una organización GitHub de SERECOLÓGICOS cuando exista (la transferencia conserva historial).
- **Entorno**: Jeff Math aceptó la sesión remota de Claude Code en la nube como entorno DEV autorizado («si en la nube»). Es una VM efímera; el estado persistente vive en GitHub.

## Repositorios anteriores
`jeffmath41/serecologicos` no fue clonado, auditado ni modificado.

## Controles de rama
| Control | Estado |
|---|---|
| Protección de `main` (PR con 1 revisión, sin force push, sin borrado) | **NO ACTIVA**. El entorno remoto no permite escribir la configuración de protección ni rulesets (HTTP 403 del proxy). Además, GitHub solo aplica protección de ramas en repos privados con plan Pro/Team o superior; plan de la cuenta no verificado. |
| Mitigación | Trabajo solo en `feature/phase-01-foundation` y PR revisada; el agente no hace push a `main` después del commit inicial. Pendiente: el titular activa la protección en Settings → Branches/Rules si su plan lo permite. |
