# Registro de riesgos y bloqueos — Fase 01

| ID | Riesgo / bloqueo | Impacto | Mitigación | Responsable | Estado |
|---|---|---|---|---|---|
| R-01 | Repositorio bajo cuenta personal `jeffmath41` (SPEC exige titular corporativo) | Propiedad empresarial no acreditada | Transferir a organización GitHub de SERECOLÓGICOS cuando exista | Jeff Math | Abierto (aceptado por el interlocutor) |
| R-02 | Protección de `main` no activa (verificado 2026-12-06: GitHub exige plan Pro para repos privados) | Cambios sin revisión en `main` | Opciones: GitHub Pro (coste, requiere aprobación), organización Team, o mantener disciplina de PR (agente sin push a `main`) | Jeff Math | Abierto |
| R-03 | Expediente Drive no disponible (conector en otra cuenta; en espera por decisión del 2026-12-06) | Sin copias de revisión en Drive | Expediente versionado solo en GitHub hasta reactivar | Jeff Math | Bloqueado |
| R-04 | DB DEV es PostgreSQL + shim, no Supabase | Diferencias de comportamiento | Repetir suites contra Supabase DEV/STAGING real | Pendiente titular Supabase | Abierto |
| R-05 | Sin proyecto Google Cloud/OAuth ni Supabase/Vercel | T01, T34, T41, despliegues bloqueados | Definir titulares y presupuesto | Empresa | Bloqueado |
| R-06 | CHIEF_ARCHITECT sin identidad verificada (correo, MFA, aprobación) | T41, T48 bloqueados | Obtener correo corporativo y aprobación | Empresa | Bloqueado |
| R-07 | Entorno DEV efímero | Pérdida de trabajo no subido | Push frecuente a la rama feature | Agente | Mitigado |
