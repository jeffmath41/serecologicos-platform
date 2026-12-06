# Registro de riesgos y bloqueos — Fase 01

| ID | Riesgo / bloqueo | Impacto | Mitigación | Responsable | Estado |
|---|---|---|---|---|---|
| R-01 | Repositorio bajo cuenta personal `jeffmath41` (SPEC exige titular corporativo) | Propiedad empresarial no acreditada | Transferir a organización GitHub de SERECOLÓGICOS cuando exista | Jeff Math | Abierto (aceptado por el interlocutor) |
| R-02 | Protección de `main` no activa (GitHub exige plan Pro en repos privados) | Cambios sin revisión en `main` | **Decisión 2026-12-06: solo planes gratuitos.** Mitigación: ningún push directo a `main`; todo por PR con CI verde y aprobación humana; el agente nunca fusiona sin pedido explícito | Jeff Math | Aceptado (limitación) |
| R-03 | Expediente Drive no disponible (conector en otra cuenta; en espera por decisión del 2026-12-06) | Sin copias de revisión en Drive | Expediente versionado solo en GitHub hasta reactivar | Jeff Math | Bloqueado |
| R-04 | DB DEV es PostgreSQL + shim, no Supabase | Diferencias de comportamiento | Repetir suites contra Supabase DEV/STAGING real | Pendiente titular Supabase | Abierto |
| R-05 | Sin proyecto Google Cloud/OAuth ni Supabase/Vercel | T01, T34, T41, despliegues bloqueados | Definir titulares y presupuesto | Empresa | Bloqueado |
| R-06 | CHIEF_ARCHITECT sin identidad verificada (correo, MFA, aprobación) | T41, T48 bloqueados | Obtener correo corporativo y aprobación | Empresa | Bloqueado |
| R-07 | Entorno DEV efímero | Pérdida de trabajo no subido | Push frecuente a la rama feature | Agente | Mitigado |
| R-08 | Vercel Hobby es solo para uso personal o no comercial según sus Términos | Una plataforma empresarial en Hobby puede incumplir los términos y ser suspendida | Usar Vercel Hobby solo para STAGING interno con datos sintéticos mientras se decide; evaluar un hosting gratuito que permita uso comercial antes de PROD | Jeff Math | Abierto (decisión pendiente) |
| R-09 | Supabase Free: sin copias automáticas ni PITR; pausa tras 7 días sin actividad | Pérdida de datos o indisponibilidad | Backup diario cifrado por GitHub Actions (también evita la pausa); simulacro DEV superado; restauración en staging pendiente | Jeff Math | Mitigado parcialmente |
| R-10 | Cuotas gratuitas (GitHub Actions 2.000 min/mes en repos privados, límites de Supabase/Vercel) | CI o servicios detenidos al agotar cuota | CI solo en PR/manual; vigilar consumo | Jeff Math | Abierto |
