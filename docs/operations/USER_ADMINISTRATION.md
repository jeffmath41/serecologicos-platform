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
Asignación solo con identidad verificada de Giovanny Guevara y aprobación explícita del interlocutor de propiedad, por un ORG_ADMIN. No se asigna por nombre.

Estado (2026-12-06): el interlocutor designó por escrito el correo de Giovanny y el del administrador inicial. Ambos son cuentas Gmail personales (riesgo R-11). Los correos no se versionan en el repositorio.

Procedimiento en staging:
1. Aplicar las migraciones 0001–0005.
2. En el SQL Editor de Supabase, el titular ejecuta `select private.bootstrap_organization('<correo del administrador>', 72);`. El código de invitación aparece una sola vez en ese resultado y no se copia a chats, logs ni informes.
3. El administrador inicia sesión con Google y acepta la invitación en `/invitations/accept`.
4. El administrador invita a Giovanny desde `/settings/users` con el rol de miembro. Giovanny inicia sesión con Google (debe tener verificación en dos pasos activa) y acepta.
5. Verificado su ingreso, el administrador le asigna CHIEF_ARCHITECT con un motivo que cite la aprobación del interlocutor. La asignación queda en auditoría.
6. Comprobar T41 y T48: puede leer y exportar auditoría, no puede aprobar decisiones empresariales, ni escalar sus propios roles, ni modificar auditoría.

## Entrega de invitaciones
Sin servicio de envío aprobado: entrega manual segura por el administrador (limitación registrada).
