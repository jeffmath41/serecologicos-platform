# Administración de usuarios

## Alta inicial (bootstrap corporativo, un solo uso)
1. El titular designa el **correo corporativo** del administrador inicial (pendiente de confirmación).
2. Un operador autorizado ejecuta, con conexión de propietario de la base de datos y solo en el entorno correspondiente:
   `SELECT private.bootstrap_organization('<correo>');`
   No está expuesto a la API (`anon`/`authenticated` sin EXECUTE).
3. Devuelve **una sola vez** el token de invitación ORG_ADMIN (72 h). Se entrega por canal corporativo seguro; nunca se registra en logs, tickets ni Drive.
4. La persona inicia sesión con Google (correo verificado) y acepta la invitación → membresía activa + rol ORG_ADMIN + eventos `USER.ACTIVATED` y `ROLE.ASSIGNED`.
5. Con un ORG_ADMIN activo, el bootstrap queda deshabilitado (`disabled_admin_exists`).

El bootstrap crea SERECOLÓGICOS (CO, America/Bogota, COP), el proyecto `UBT-EL-TUNAL` en `draft` (inicialización del registro, **no** avance real) y cinco fases propuestas `proposed_unvalidated`. NIT, razón social, fechas, responsable y presupuesto quedan nulos. Confirmar los datos con la empresa antes de ejecutarlo en PROD.

## Operaciones (vía RPC auditadas)
`create_invitation`, `revoke_invitation`, `accept_invitation`, `set_membership_status` (suspender/revocar/reactivar, motivo obligatorio), `set_membership_role` (motivo obligatorio). Reglas: sin autoasignación ni autocambio de estado; roles privilegiados solo con `role.assign_privileged`; último ORG_ADMIN protegido; no se borran evidencias de exusuarios.

## CHIEF_ARCHITECT
Asignación solo con identidad verificada de Giovanny Guevara (correo corporativo individual, MFA) y aprobación corporativa explícita, por un ORG_ADMIN. **Pendiente**: correo y aprobación. No se asigna por nombre.

## Entrega de invitaciones
Sin servicio de envío aprobado: entrega manual segura por el administrador (limitación registrada).
