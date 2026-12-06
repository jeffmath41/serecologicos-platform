# SERECOLÓGICOS — SPEC 01: Platform Foundation

| Campo | Valor |
|---|---|
| ID | SERECO-SPEC-001 |
| Versión | 1.3 — Greenfield / Cloud-only |
| Estado | Propuesto para aprobación e implementación |
| Proyecto inicial | Unidad de Biotransformación (UBT), El Tunal |
| Repositorio nuevo | `serecologicos-platform` (privado) |
| Propiedad | SERECOLÓGICOS, bajo titular GitHub autorizado |
| Método | Spec-Driven Development (SDD), Claude Code |
| Entrega objetivo | v0.1.0 |
| Esfuerzo orientativo | 10 jornadas; sujeto a accesos, revisión y pruebas |

## 0. Precedencia y decisión Greenfield

Este documento reemplaza íntegramente el SPEC 01 v1.2, v1.1 y versiones anteriores en lo relativo a la fundación de la plataforma, incluida cualquier instrucción de auditar, reutilizar, migrar o refactorizar un repositorio preexistente. Si existe un MASTER SPEC aprobado, conservar sus requisitos compatibles; registrar contradicciones antes de implementar. Si no existe, documentar esta ausencia y utilizar este SPEC como autoridad de alcance de la Fase 01, sin inventar aprobaciones.

La plataforma se construirá desde cero. El repositorio anterior de la planta, sus modelos 3D, bases de datos y despliegues permanecerán independientes e intactos. No clonar código de ellos, no reutilizar credenciales ni importar datos sin autorización específica posterior. Google Workspace existente alojará el expediente documental de desarrollo desde esta fase; la ingestión de documentos industriales por la aplicación sigue fuera de alcance.

El titular exacto en GitHub y la cuenta corporativa del administrador inicial deben verificarse. Jeferson Martínez es el interlocutor de propiedad mencionado para el proyecto, no una identidad GitHub verificada. Si faltan permisos, continuar únicamente en un entorno remoto corporativo autorizado, si existe; de lo contrario detener la ejecución. No asumir que una cuenta personal autenticada es la cuenta corporativa autorizada.

## Mandato corporativo: cero almacenamiento y ejecución en el ordenador personal

El desarrollo será exclusivamente remoto, mediante navegador y un entorno de ejecución aprobado y controlado por SERECOLÓGICOS (preferentemente GitHub Codespaces corporativo o VM corporativa equivalente). Claude Code se ejecutará dentro de dicho entorno, sujeto a autorización de uso del proveedor de IA, instalación, red y costes. No instalar Claude Code, Git, Node, Docker ni herramientas del proyecto en el ordenador de Giovanny; no clonar, descargar, sincronizar ni almacenar código, documentos, secretos, backups o datos en ese equipo. No utilizar Drive para escritorio ni montajes sincronizados personales. El navegador actúa como terminal de acceso; las políticas de caché, descargas, portapapeles y acceso desde dispositivos no gestionados deben ser definidas por TI. No se puede garantizar ausencia absoluta de caché del navegador; si se exige, usar escritorio remoto corporativo con restricciones de transferencia y dispositivo autorizado.

Google Drive de Jeferson Martínez: utilizar una unidad compartida de Google Workspace propiedad de la empresa, administrada por Jeferson, o una carpeta de su Drive corporativo expresamente autorizada si no hay unidad compartida disponible. No asumir acceso a su cuenta ni pedir su contraseña. Solicitar enlace/ID de carpeta o unidad y permisos delegados mínimos. No crear carpetas en otro Drive por defecto. El código ejecutable, historial Git, migraciones y CI permanecen en GitHub privado corporativo; Drive es el expediente documental, no un sistema de archivos de ejecución ni sustituto de Git. Los archivos temporales de compilación y checkout existen únicamente dentro del entorno remoto autorizado; secretos en gestores corporativos, no en Drive. Bases de datos y copias cifradas en servicios corporativos autorizados. No usar equipos o cuentas personales como contingencia.

Estructura documental a crear dentro de la ubicación aprobada (reutilizar carpetas existentes si coinciden, sin mover ni borrar archivos):

```text
SERECOLOGICOS_PROJECT_INTELLIGENCE/
  00_GOBERNANZA_Y_ACCESOS/
  01_ESPECIFICACIONES/FASE_01/
  02_ARQUITECTURA_Y_ADR/
  03_PLANIFICACION_Y_SEGUIMIENTO/
  04_PRUEBAS_Y_EVIDENCIAS/
  05_AUDITORIA_Y_ACEPTACION/
  06_MANUALES_Y_OPERACION/
  07_INFORMES_GERENCIALES/
  08_DOCUMENTACION_UBT/  # sin ingestión automática en fase 01
```

Publicar SPEC y prompt en 01_ESPECIFICACIONES/FASE_01; registrar versiones, enlaces, responsable y commit correspondiente en un índice documental. Mantener especificaciones técnicas versionadas en GitHub y publicar copias de revisión/aceptación en Drive, sin sincronización bidireccional automática. Los originales industriales permanecen en Drive; no duplicarlos en GitHub. Publicar informes sanitizados, evidencias de pruebas, decisiones y manuales al cierre de cada puerta de control mediante interfaz web o integración corporativa aprobada con acceso limitado a la carpeta. La autorización documental de este flujo de trabajo no equivale a habilitar la ingestión Drive en la aplicación. No incorporar secretos, volcados de base de datos ni logs sensibles al expediente. Si falta acceso a Drive, registrar bloqueo y no crear una ubicación alternativa personal.

Antes de iniciar: verificar propietario GitHub, carpeta Drive autorizada, identidad delegada, entorno remoto, política de tratamiento de datos por Claude Code, disponibilidad de Docker remoto o base de datos DEV aislada, presupuesto y controles de acceso. Si falta entorno remoto autorizado, detener la ejecución; no continuar en el ordenador personal. Verificar al cierre que el repositorio, documentos, entornos, respaldos y credenciales están bajo control empresarial y que no se ha requerido almacenamiento local en el equipo personal. Revisar accesos al finalizar según política, preservando la autorización vigente del Arquitecto Principal; cerrar o eliminar entornos remotos efímeros solo después de preservar los cambios autorizados. Registrar las limitaciones sin afirmar garantías no verificadas.

## Mandato de gobernanza — Arquitecto Principal (v1.3)

Giovanny Guevara será el Arquitecto Principal de la Plataforma, rol `CHIEF_ARCHITECT`, con acceso técnico integral autorizado a todos los proyectos, módulos presentes y futuros, documentación e infraestructura del proyecto SERECOLÓGICOS. Jeferson Martínez actúa como interlocutor de propiedad empresarial; la empresa conserva titularidad, facturación, control de accesos y aprobación de obligaciones empresariales. La designación es un requisito de implementación, no evidencia de permisos ya concedidos.

| Recurso | Acceso del Arquitecto Principal |
|---|---|
| GitHub corporativo | Administración del nuevo repositorio, ramas, CI/CD y configuración técnica |
| Drive corporativo de Jeferson | Lectura, edición, creación y gestión de toda la documentación del proyecto |
| Entorno remoto | Administración técnica y ejecución autorizada, sin almacenamiento local |
| Supabase/PostgreSQL | Administración técnica, migraciones, datos y respaldos autorizados |
| Vercel y Google Cloud | Administración técnica, OAuth, configuración y despliegues autorizados |
| Aplicación | Acceso a todos los proyectos y módulos de la organización, incluido control financiero y operación para supervisión técnica |
| Agentes futuros | Configuración, ejecución, supervisión y suspensión; sin autoaprobación |
| Auditoría | Consulta y exportación integral; sin modificación, eliminación ni fabricación de eventos |

El acceso integral se circunscribe a SERECOLÓGICOS y al proyecto autorizado, no a otros clientes, organizaciones o archivos personales de Jeferson. No implica aprobación de gastos, contratos, pagos, obligaciones empresariales ni autoaprobación de cambios reservados a revisión independiente. Las operaciones sensibles, destructivas y de producción conservan sus puertas de aprobación. Las credenciales y secretos se gestionan mediante mecanismos corporativos; no se exponen en la interfaz ni se comparten cuentas. La administración técnica privilegiada de infraestructura se realiza por una identidad individual, MFA obligatorio, sesiones controladas y registro de actividad; no utilizar claves que eluden RLS en solicitudes humanas ordinarias. El uso excepcional de privilegios de infraestructura requiere justificación, autorización según política y registro externo cuando sea viable.

Alta: verificar el correo individual autorizado de Giovanny, obtener aprobación corporativa explícita, invitar y verificar identidad, asignar `CHIEF_ARCHITECT` mediante procedimiento restringido, registrar el evento y probar los accesos efectivos. No asignar el rol por nombre, dominio o email sin identidad verificada. La asignación y revocación del rol requieren autoridad corporativa explícita; prohibir autoasignación, autoescalada y delegación no autorizada. Mantener el rol durante el ciclo de vida autorizado de la plataforma, con revisión periódica y revocación según política empresarial. No revocar automáticamente el acceso del arquitecto al terminar una fase.

En G0 verificar y documentar identidad y matriz de accesos de infraestructura; si no se han concedido, registrar bloqueo sin sustituir cuentas. En G2 probar permisos positivos y negativos del rol; en G5 verificar accesos efectivos y evidencias de aprobación, sin imprimir secretos. Los futuros SPEC deberán heredar este mandato y ampliar el catálogo de permisos explícitamente al habilitar módulos nuevos. No conceder permisos a funcionalidades aún deshabilitadas.

## 1. Misión y producto objetivo

Construir una plataforma privada para que SERECOLÓGICOS pueda ver, controlar y auditar la gestión del proyecto industrial UBT durante formulación, ingeniería, construcción, puesta en marcha y operación. La Fase 01 entrega una base funcional, segura, trazable y mantenible incluso sin IA. La información oficial pertenece a la empresa; los futuros agentes tendrán capacidades delimitadas y nunca podrán aprobar sus propias propuestas.

Objetivos: identidad corporativa, aislamiento de datos, gestión básica de proyectos, administración de usuarios, auditoría de acciones, infraestructura mínima de trabajos persistentes, observabilidad, despliegue reproducible y recuperación. No inventar avances, fechas, presupuesto, responsables, capacidad validada ni indicadores.

## 2. Alcance y trazabilidad de requisitos

| ID | Requisito obligatorio | Evidencia mínima |
|---|---|---|
| F01-01 | Repositorio nuevo privado | Titular confirmado, URL, visibilidad, rama y primer commit |
| F01-02 | Arquitectura y estructura | ADR, build, lockfile, límites de módulos |
| F01-03 | Entornos aislados | Configuración DEV/STAGING/PROD y verificación |
| F01-04 | Base de datos | Migraciones reproducibles y pruebas de integridad |
| F01-05 | Autenticación | Flujo OAuth y denegación real |
| F01-06 | Usuarios | Invitación, activación, suspensión y revocación |
| F01-07 | RBAC | Matriz de permisos y pruebas RLS |
| F01-08 | Organizaciones | Configuración y aislamiento multiempresa |
| F01-09 | Proyectos | CRUD autorizado sin borrado físico ordinario |
| F01-10 | Interfaz | Flujos reales, responsive y accesibles |
| F01-11 | Auditoría | Eventos transaccionales y consulta protegida |
| F01-12 | Trabajos persistentes | Ejecutor de prueba, reintentos y recuperación |
| F01-13 | Observabilidad | Salud, errores, identificadores y estado |
| F01-14 | Seguridad | Modelo de amenazas y controles comprobados |
| F01-15 | CI/CD | Pipeline, PR revisada y despliegue autorizado |
| F01-16 | Respaldo | Restauración comprobada |
| F01-17 | Pruebas | Matriz de resultados y evidencias |
| F01-18 | Documentación | Manuales, ADR, aceptación y transferencia |

Fuera de alcance: RAG, lectura masiva de Drive, agentes LLM, informes inteligentes, Gantt, control financiero avanzado, compras, producción BSF, biodigestor, gemelo digital, IoT y control de equipos. Definir puntos de integración mínimos; no crear servicios vacíos ni endpoints funcionalmente falsos. No instalar librerías de IA ni consumir APIs de modelos en esta fase.

## 3. Arquitectura y decisiones técnicas

Monolito modular: navegador → aplicación Next.js → servicios de dominio/autorización → PostgreSQL/Supabase. Supabase Auth integra Google OAuth. Auditoría transaccional en base de datos. Cola PostgreSQL y ejecutor independiente mínimo. Los futuros servicios Python/FastAPI se separarán cuando exista una necesidad demostrada. No introducir Kubernetes, microservicios distribuidos ni infraestructura de mensajería adicional sin ADR aprobado.

Stack propuesto: Next.js App Router, React, TypeScript estricto, Tailwind CSS, Lucide, componentes accesibles Radix/shadcn cuando aporten valor, Zod, React Hook Form cuando sea necesario, PostgreSQL, Supabase Auth/Storage, pnpm, Vitest, Playwright, GitHub Actions y Vercel. Logs estructurados; OpenTelemetry si es compatible y económicamente viable. Seleccionar versiones soportadas y compatibles comprobando documentación oficial en el momento de inicializar; fijarlas en lockfile y registrar Node/pnpm. No inventar versiones ni precios.

Reglas: separación UI/dominio/persistencia; acciones sensibles en servidor; denegación por defecto; mínimo privilegio; validación en límites de confianza; transacciones; idempotencia; configuración versionada; migraciones explícitas; prohibir `any` injustificado y secretos en cliente. Reutilizar servicios centrales, no duplicarlos en futuros módulos.

## 4. F01-01 — Creación del repositorio

1. Confirmar propietario autorizado y que el nombre está libre; verificar identidad activa (`gh auth status`, sin mostrar tokens), permisos y organización. Registrar resultado sanitizado.
2. Crear repositorio privado `serecologicos-platform` solamente bajo el titular corporativo aprobado. Si el nombre existe, detener la creación remota y solicitar decisión; no sobrescribir ni elegir sufijos unilateralmente.
3. Inicializar `main`, añadir README, SECURITY, CLAUDE, ROADMAP, CHANGELOG, .gitignore, .env.example y SPEC. No incluir una licencia open source; texto propietario solo tras aprobación del titular.
4. Primer commit sin secretos; configurar rama `feature/phase-01-foundation` y PR. Proteger `main` con revisiones, checks y restricciones de borrado/force push según plan disponible. Si alguna protección no está disponible, registrar limitación y mitigación; no declarar que está activa.
5. Registrar URL, propietario, visibilidad, commit y controles en `docs/audit/PHASE_01_REPOSITORY_INITIALIZATION.md`. No alterar repositorios anteriores.

Ejemplo de comandos exclusivamente en terminal remoto corporativo, solo después de confirmar propietario y autorización de creación:

```bash
gh auth status
gh repo create "$AUTHORIZED_OWNER/serecologicos-platform" --private --clone
cd serecologicos-platform
# Crear archivos iniciales y revisar que no haya secretos antes de commit.
git add README.md CLAUDE.md SECURITY.md ROADMAP.md CHANGELOG.md .gitignore .env.example specs
git commit -m "chore: initialize SERECOLOGICOS platform"
git branch -M main
git push -u origin main
git switch -c feature/phase-01-foundation
```

Adaptar comandos al estado real del repositorio, comprobar cada salida y no publicar si faltan autorizaciones. No incluir credenciales en argumentos o URL de Git.

## 5. F01-02 — Estructura inicial

```text
serecologicos-platform/
├── CLAUDE.md
├── README.md
├── SECURITY.md
├── CONTRIBUTING.md
├── CHANGELOG.md
├── ROADMAP.md
├── .env.example
├── .gitignore
├── package.json
├── pnpm-lock.yaml
├── pnpm-workspace.yaml
├── specs/
│   ├── 00_MASTER_SPEC.md  # solo si aprobado; de otro modo registrar pendiente
│   └── 01_PLATFORM_FOUNDATION.md
├── apps/web/src/
│   ├── app/
│   ├── components/
│   ├── features/
│   ├── server/
│   └── lib/
├── packages/             # crear solo paquetes con código real
│   ├── domain/
│   ├── database/
│   ├── permissions/
│   ├── validation/
│   └── audit/
├── services/workers/
├── supabase/
│   ├── migrations/
│   ├── tests/
│   └── seed.sql
├── tests/{unit,integration,security,e2e}/
├── docs/{architecture,decisions,operations,audit,progress}/
└── .github/workflows/
```

No exigir monorepo complejo si una aplicación modular resulta suficiente; justificar estructura efectiva. Reservar integraciones Workspace mediante interfaces/documentación, sin credenciales Drive. Fases 02–11 estarán en ROADMAP como pendientes, no como SPEC supuestamente aprobados.

## 6. F01-03 — Entornos y propiedad de infraestructura

| Entorno | Datos | Infraestructura | Uso |
|---|---|---|---|
| DEV | Sintéticos | Supabase y app dentro del entorno remoto DEV autorizado | Desarrollo y pruebas |
| STAGING | Sintéticos o anonimizados autorizados | Proyecto aislado, OAuth y secretos propios | Integración y aceptación |
| PROD | Reales autorizados | Proyecto corporativo independiente | Operación |

Nuevo proyecto Supabase y Vercel para la plataforma, con separación efectiva entre staging y producción. Proyecto Google Cloud/OAuth independiente de otros productos, según configuración corporativa. Google Workspace existente. No reutilizar claves. No contratar servicios de pago sin aprobación. Si no se puede desplegar un entorno, declararlo bloqueado y continuar únicamente en DEV remoto autorizado; no utilizar producción como staging.

Archivo `.env.example` orientativo (sin valores sensibles):

```dotenv
APP_ENV=development
NEXT_PUBLIC_APP_URL=
NEXT_PUBLIC_APP_NAME=SERECOLOGICOS
NEXT_PUBLIC_SUPABASE_URL=
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=
SUPABASE_SECRET_KEY=
INITIAL_ORGANIZATION_SLUG=serecologicos
INITIAL_ADMIN_EMAIL=
LOG_LEVEL=info
OTEL_EXPORTER_OTLP_ENDPOINT=
WORKER_ENABLED=false
WORKER_MAX_CONCURRENCY=2
WORKER_MAX_ATTEMPTS=3
AI_ENABLED=false
```

Adaptar nombres al SDK; credenciales OAuth se configuran donde corresponda sin duplicarlas. Secretos únicamente en gestor autorizado/servidor, nunca `NEXT_PUBLIC_*`, logs, commits o informes. Validar variables al arrancar. Escaneo de secretos en CI. Rotar cualquier secreto expuesto y documentar incidente sin copiarlo. Identificar visualmente staging/dev. Verificar región de datos, condiciones comerciales, capacidad de respaldo y tratamiento de información antes de producción.

## 7. F01-04/F01-08 — Modelo de datos y organizaciones

Todas las entidades empresariales tienen alcance explícito de organización, y de proyecto cuando aplique. UUID, timestamps UTC (`timestamptz`), índices de FK y filtros, restricciones de unicidad y checks, integridad referencial, borrado restringido, control de concurrencia mediante `version` cuando proceda. Fechas de negocio en `date`; mostrar zona `America/Bogota` configurable. Usar migraciones SQL ordenadas, versionadas, reproducibles en base vacía; no editar migraciones ya aplicadas. Seeds sintéticos exclusivamente en DEV/test; bootstrap corporativo separado e idempotente.

### 7.1 Tablas y campos mínimos

| Tabla | Campos mínimos / restricciones |
|---|---|
| organizations | id, name, legal_name nullable, slug UNIQUE, tax_id nullable, country_code, timezone, currency, status, created_at, updated_at |
| organization_settings | organization_id PK/FK, configuración validada, version, updated_at |
| profiles | id FK auth.users, display_name, email, avatar_url nullable, job_title nullable, preferred_language, timestamps |
| organization_memberships | id, organization_id, user_id, status, invited_by, joined_at, suspended_at, timestamps, UNIQUE(org,user) |
| roles | id, organization_id o catálogo global explícito, code, name, status |
| permissions | id, code UNIQUE, description |
| role_permissions | role_id, permission_id, UNIQUE(role,permission) |
| membership_roles | membership_id, role_id, UNIQUE(membership,role), integridad de alcance |
| invitations | id, organization_id, email normalizado, token_hash, expires_at, status, invited_by, accepted_by, accepted_at, timestamps |
| projects | id, organization_id, code, name, description, location, project_type, lifecycle_status, planned_start_date/end_date, actual_start_date/end_date, manager_user_id, created_by, timestamps, archived_at, version; UNIQUE(org,code), UNIQUE(org,id) |
| project_members | organization_id, project_id, membership_id, status, assigned_by, timestamps; UNIQUE(project,membership) |
| project_phases | id, organization_id, project_id, code, name, sequence, status, timestamps; UNIQUE(project,code) |
| audit_events | ver sección 11 |
| security_events | id, organization_id nullable, actor_id nullable, action, result, sanitized_details, request_id, created_at |
| jobs | ver sección 12 |
| job_attempts | id, job_id, attempt_number, worker_id, started_at, completed_at, status, error_code, UNIQUE(job,attempt_number) |
| notifications | id, organization_id, recipient_id, type, resource reference, read_at, created_at; solo notificaciones internas necesarias |
| feature_flags | organization_id, key, enabled, version, updated_by, updated_at, UNIQUE(org,key) |

Definir SQL exacto, nulabilidad, constraints y políticas en migraciones. Usar FK compuestas para impedir asociar filas de otra organización: p. ej. `(organization_id,project_id)` referencia `(organization_id,id)` de projects. Aplicar equivalente a membresías, roles y responsables. No almacenar contraseñas ni tokens OAuth de identidad en tablas empresariales. Restringir acceso a perfiles y eventos de seguridad; no permitir enumeración de correos de otras organizaciones.

### 7.2 Estados iniciales

Organización: active, suspended, archived. Membresía: invited, active, suspended, revoked. Invitación: pending, accepted, expired, revoked. Proyecto: draft, planning, engineering, construction, commissioning, operational, on_hold, completed, cancelled, archived. Definir transiciones permitidas y razones exigidas; impedir saltos arbitrarios y cambios de una fase sin autorización. Suspender un proyecto no es eliminarlo. No permitir que el último administrador activo se retire sin transferencia controlada.

### 7.3 Bootstrap empresarial

```yaml
organization:
  name: SERECOLÓGICOS
  slug: serecologicos
  country_code: CO
  timezone: America/Bogota
  currency: COP
  status: active
project:
  code: UBT-EL-TUNAL
  name: Unidad de Biotransformación El Tunal
  location: El Tunal
  project_type: industrial_biotransformation
  lifecycle_status: draft
  planned_start_date: null
  planned_end_date: null
  manager_user_id: null
```

El estado `draft` es inicialización del registro, no una afirmación del avance real. Confirmar los datos con la empresa antes de bootstrap de PROD. NIT, razón social legal, presupuesto y fechas no confirmados quedan nulos. 6 t/d es una base preliminar mencionada, no un indicador oficial; se incorporará en Evidence Engine con fuente y validación. Crear fases propuestas (formulación, ingeniería, construcción, puesta en marcha, operación) como no validadas. No mostrar 0% si no existe línea base.

## 8. F01-05/F01-06 — Identidad, sesiones y usuarios

Flujo: login Google OAuth → callback validado (state/PKCE según SDK) → identidad verificada → invitación/membresía activa → autorización de organización/proyecto → acceso. Sin registro empresarial público. Si el proveedor crea una identidad técnica sin invitación, esta no obtiene membresía ni acceso. Un correo con dominio correcto no basta. Validar correo verificado y coincidencia con invitación; configurar dominios permitidos tras confirmación. MFA conforme a política Workspace y verificación de requisitos adicionales si procede; no afirmar MFA efectivo sin prueba.

Invitaciones de uso único, token aleatorio de alta entropía almacenado como hash, expiración, revocación, coincidencia de correo, aceptación transaccional y protección contra reuso concurrente. La duración inicial propuesta es 72 horas, configurable y aprobable. Entrega mediante canal corporativo autorizado; no enviar mensajes reales de prueba sin permiso. Si no hay servicio de envío, habilitar entrega manual segura por administrador y documentar limitación.

Alta inicial: titular designa correo corporativo → bootstrap server-side de un solo uso → OAuth verificado → membresía y rol ORG_ADMIN → evento de auditoría → deshabilitar bootstrap. Prohibido administrador predefinido por contraseña o endpoint abierto. Separar administrador técnico de autoridad empresarial.

Sesiones: cookies seguras y configuración compatible con SDK, verificación server-side, logout, expiración y revalidación de membresía en cada acceso sensible. Suspensión/revocación impide acceso a datos incluso con token anterior aún válido. No confiar solo en claims de rol almacenados en JWT. Registrar login permitido/denegado y logout cuando sea observable; limitar detalles de identidad en eventos. Prevenir redirecciones abiertas y enumeración. No solicitar scopes Drive en fase 01.

Administración: listar usuarios con paginación, invitar, asignar roles permitidos, vincular a proyectos, suspender/revocar/reactivar de forma autorizada, consultar historial. No borrar evidencias de exusuarios. Registrar actor y motivo en cambios sensibles.

## 9. F01-07 — RBAC y RLS

Roles iniciales: CHIEF_ARCHITECT, ORG_ADMIN, EXECUTIVE, PROJECT_MANAGER, ENGINEER, FINANCE, PROCUREMENT, OPERATOR, AUDITOR, VIEWER. Identidades futuras de servicio separadas; no implementarlas como cuentas humanas compartidas.

| Recurso | Admin | Gerencia | Director | Ingeniero | Finanzas | Auditor | Consulta |
|---|---|---|---|---|---|---|---|
| Organización | administrar | leer | leer | leer | leer | leer | leer limitada |
| Usuarios/roles | administrar | leer limitado | miembros de proyecto | no | no | leer según alcance | no |
| Proyectos | administrar | administrar | editar asignados | leer asignados | leer asignados | leer autorizado | leer asignados |
| Auditoría | leer | leer | leer proyecto | no por defecto | no por defecto | leer/exportar autorizado | no |
| Configuración técnica | administrar | leer limitado | no | no | no | no | no |
| Trabajos de sistema | administrar | estado limitado | no por defecto | no | no | leer autorizado | no |

El rol CHIEF_ARCHITECT complementa la matriz anterior: administración técnica de organización, usuarios, proyectos, configuración y trabajos; lectura/exportación de auditoría; alcance organizacional explícito para todos los proyectos sin membresía individual en cada uno. No incluye aprobación empresarial ni escritura directa de auditoría. La asignación de roles privilegiados y la modificación del propio rol requieren autorización independiente. El catálogo deberá incluir un permiso explícito de alcance global dentro de la organización, evaluado por RLS y servidor, nunca un bypass general.

Compras/operación reciben lectura de proyectos asignados en fase 01; permisos especializados futuros deshabilitados. Definir permisos granulares (`organization.read/update`, `user.read/invite/suspend`, `role.assign`, `project.read/create/update/archive/members.manage`, `audit.read/export`, `job.read/retry/cancel`, `settings.read/update`). No inferir aprobación técnica/financiera de privilegios administrativos. Gerencia y auditoría pueden obtener alcance org-wide solo mediante permiso explícito aprobado; usuarios ordinarios requieren asignación al proyecto. Denegar accesos no definidos.

Servicio central `requirePermission(context, permission)`: identidad derivada de sesión validada, organización y proyecto resueltos en servidor; comprobar membresía activa, estado de organización, alcance y permisos. Nunca confiar en actor enviado por cliente. Restringir asignación de roles a administradores autorizados y evitar autoescalada, roles de otra organización y eliminación del último administrador.

RLS habilitada en todas las tablas expuestas; SELECT/INSERT/UPDATE explícitos, DELETE denegado por defecto. UPDATE con USING y WITH CHECK. Proteger Storage privado mediante políticas de objeto/organización/proyecto. Roles privilegiados que eluden RLS solo para operaciones internas justificadas; no usar service key como cliente habitual de solicitudes humanas. Revocar grants innecesarios. Funciones SECURITY DEFINER solo si imprescindibles, con search_path fijo, permisos EXECUTE restringidos, entradas verificadas y pruebas anti-escalada. Evitar recursión de políticas y filtraciones mediante vistas/RPC.

Ejemplo conceptual (no ejecutar sin implementar función y probarla):

```sql
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
CREATE POLICY projects_select_authorized ON public.projects
FOR SELECT TO authenticated
USING (private.can_access_project(organization_id, id, auth.uid(), 'project.read'));
```

Pruebas directas con usuarios de dos organizaciones y dos proyectos dentro de una misma organización: leer y escribir registros propios según rol, denegar ajenos, denegar suspended, comprobar Storage y RPC, manipulación de IDs, actualizaciones de tenant y permisos caducados. No basta probar ocultación de botones.

## 10. F01-09/F01-10 — Proyecto y experiencia de usuario

Funciones reales: crear/listar/editar/archivar proyecto, asignar responsable miembro activo de misma organización, gestionar miembros, configurar etapas, visualizar historial. Validar fechas (fin >= inicio si ambas existen), códigos, longitudes, transiciones y concurrencia. No realizar borrado físico ordinario. Las operaciones sensibles solicitan motivo y confirmación; persistir error y no mostrar éxito anticipado.

| Ruta propuesta | Contenido |
|---|---|
| /login, /access-denied | Login corporativo, error controlado |
| /dashboard | Organización, proyectos visibles, actividad reciente y estado real |
| /projects, /projects/new | Listado, búsqueda, filtros, creación |
| /projects/[id] | Ficha, etapas, información desconocida explícita |
| /projects/[id]/members | Asignaciones autorizadas |
| /projects/[id]/activity | Historial filtrado |
| /projects/[id]/settings | Edición y archivado |
| /settings/users | Usuarios e invitaciones |
| /settings/roles | Matriz de roles/permisos |
| /settings/organization | Configuración empresarial |
| /profile | Perfil propio |
| /audit | Eventos, filtros y detalle |
| /system | Estado técnico autorizado |
| /system/jobs | Cola, detalle, reintento/cancelación autorizados |
| /settings | Configuración |

Diseño corporativo industrial sobrio; español, sidebar persistente en desktop, navegación plegable móvil, navbar con contexto de organización/proyecto, tablas compactas, estados de carga/vacío/error, formularios validados y navegación por teclado. Paleta neutra con verde discreto; no neón ni imágenes decorativas obligatorias. Contraste y foco visibles; etiquetas y mensajes accesibles. Probar anchos móvil/tablet/desktop. Módulos futuros identificados como no habilitados, sin falsas métricas ni botones inertes que prometan funcionalidad. Feature flags y permisos controlan servidor además de interfaz. Dashboard no debe mostrar estado saludable sin comprobación ni números de ejemplo en PROD.

## 11. F01-11 — Auditoría básica y seguridad de eventos

`audit_events`: id UUID, organization_id, project_id nullable, actor_type (user/system/agent futuro), actor_id, action, resource_type/id, before_data/after_data JSONB filtrados, reason, correlation_id, request_id, source, created_at asignado por DB, schema_version. Añadir índices por organización/fecha, proyecto/fecha, actor y acción. Para intentos no autenticados o sin organización, usar `security_events` con mínimos datos y alcance de acceso restringido.

Catálogo mínimo: AUTH.LOGIN_SUCCESS, AUTH.LOGIN_DENIED, AUTH.LOGOUT; USER.INVITED/ACTIVATED/SUSPENDED/REVOKED/REACTIVATED; ROLE.ASSIGNED/REVOKED; ORGANIZATION.UPDATED; SETTINGS.UPDATED; PROJECT.CREATED/UPDATED/ARCHIVED/STATUS_CHANGED/MEMBER_ADDED/MEMBER_REMOVED; JOB.CREATED/STARTED/COMPLETED/FAILED/CANCELLED/RETRIED; SECURITY.PERMISSION_DENIED.

Ejemplo: PROJECT.STATUS_CHANGED conserva `before_data={lifecycle_status:draft}`, `after_data={lifecycle_status:planning}`, actor, fecha, justificación y correlation_id. Los registros de cambios deben crearse en la misma transacción que la mutación obligatoria: si auditoría falla, revertir. Implementar mediante función transaccional/RPC o triggers con contexto de actor verificado; evitar doble registro y elusión por escrituras directas. No confiar en actor o fecha suministrados por cliente. Intentos fallidos se registran fuera de transacción revertida. Definir qué eventos son obligatorios para cada operación.

Solo anexado para roles ordinarios; impedir INSERT directo fabricado, UPDATE, DELETE y TRUNCATE no autorizados. No afirmar inmutabilidad absoluta ante propietarios de DB. Filtrar secretos, tokens, datos personales innecesarios. Política de retención y exportación aprobada por empresa; cambios privilegiados documentados. UI permite filtrar fecha, actor, proyecto, acción; ver diferencias y motivos; exportar CSV autorizado con protección contra fórmulas de hoja de cálculo y registrar exportación. No exponer eventos de terceros fuera de alcance.

## 12. F01-12 — Cola persistente y ejecutor de prueba

Tabla jobs: id, organization_id, project_id nullable, job_type, status, priority, payload/result JSONB validados, attempts/max_attempts, idempotency_key, available_at, started_at/completed_at, heartbeat_at, lease_expires_at, worker_id, lease_token o fencing token, created_by, error_code, created_at/updated_at, cancel_requested_at. Restricción única de idempotencia dentro del alcance apropiado. job_attempts registra cada ejecución sin sobrescribir historial.

Estados: queued → running → completed/failed/cancelled; retry recuperable vuelve a queued con backoff y límite. Cancelación queued inmediata; running cooperativa, sin afirmar cancelación hasta confirmación. Reclamar atómicamente mediante `FOR UPDATE SKIP LOCKED` o equivalente, con lease y token de asignación. Heartbeat y finalización condicionados al lease vigente; evitar que worker antiguo sobrescriba resultado después de recuperación. Recuperar leases expirados; limitar intentos y concurrencia. Semántica al menos una vez, handlers idempotentes. Backoff exponencial con jitter y límite. No ejecutar payload como código. Validar tipo y parámetros, restringir tamaño y recursos; resultados sanitizados.

Tipos permitidos: `system.health_check`, `system.test_execution`, `system.test_failure`, `system.test_retry`. Sin LLM ni acciones externas. Proveer ejecutor reproducible en DEV remoto, scripts y pruebas de reinicio/concurrencia. Si no hay worker de producción autorizado, mostrar explícitamente «worker no habilitado» y no ofrecer trabajos que queden indefinidamente en cola. Capacidad de producción pendiente no se confunde con prueba DEV remota superada.

## 13. F01-13 — Observabilidad

`GET /api/health/live`: respuesta mínima de proceso; `/api/health/ready`: dependencias críticas con timeout, sin detalles sensibles; `/api/system/status`: estado autorizado de componentes. No publicar configuración, nombres internos, stack traces o credenciales. Definir degradación y distinguir «no configurado», «no comprobado», «disponible» y «fallo». No marcar Google Drive/IA como conectados.

Logs JSON: timestamp, level, service, event, request_id/correlation_id, duration_ms, result, organization_id si necesario. Redactar secretos, tokens, contenido documental, cuerpos completos y PII innecesaria. Medir disponibilidad, latencia, tasa de errores, cola pendiente/fallida, heartbeat, almacenamiento, accesos rechazados y última copia de seguridad cuando existan datos. Configurar alertas técnicas mínimas si infraestructura autorizada; documentar destinatarios y límites. No fabricar métricas.

## 14. F01-14 — Seguridad y amenazas

| Amenaza | Control verificable |
|---|---|
| Acceso externo | OAuth, invitaciones, membresía, rate limit |
| Acceso cruzado | RLS, FK compuestas, pruebas directas |
| Escalada | RBAC servidor, RPC restringidas, último administrador |
| Robo de secretos | Gestor de secretos, escaneo CI, rotación, cookies seguras |
| SQLi/XSS/CSRF | Parametrización, validación, escape, CSP, origen/CSRF |
| Manipulación de auditoría | Transacciones, grants restrictivos, append-only ordinario |
| Abuso | Límites persistentes/distribuidos compatibles con serverless |
| Dependencias comprometidas | Lockfile, revisión y análisis de vulnerabilidades |
| Fallo de worker | Lease, fencing, idempotencia y límites |
| Datos expuestos en logs | Redacción y acceso restringido |

HTTPS, CSP compatible, frame-ancestors, referrer policy, cabeceras seguras, validación de entradas, evitar SSRF en cualquier URL procesada, no CORS permisivo. Revisar configuración de caché para datos privados; no cache compartida entre usuarios/tenants. Acciones de administración registradas y con reautorización cuando proceda. Preparar SECURITY.md con canal interno de reporte. No declarar cumplimiento legal certificado; validar política de privacidad y protección de datos aplicable con empresa.

Feature flags: `project_management_basic`, `user_management`, `audit_engine` habilitados tras pruebas; `google_drive_ingestion`, `knowledge_rag`, `agent_orchestrator`, `financial_engine`, `advanced_scheduling`, `reporting_engine`, `digital_twin`, `industrial_control` deshabilitados. No sustituir permisos con flags. No conceder acceso privilegiado a futuros agentes.

## 15. Contratos de API y validación

Usar Server Actions o Route Handlers con servicio de dominio compartido. Exponer API versionada solo cuando sea necesaria. Contratos propuestos: GET /api/v1/me, /organizations, /organizations/:id, /users, /roles, /projects, /projects/:id, /audit/events, /jobs, /jobs/:id; PATCH /organizations/:id, /projects/:id; POST /invitations, /users/:id/suspend, /projects, /projects/:id/archive, /jobs/:id/retry, /jobs/:id/cancel. Añadir contratos de membresías/roles e invitación-aceptación según flujo real. Identidad de actor obtenida en servidor; campos permitidos explícitos, paginación y límites de exportación. Aplicar validación de esquemas y no permitir mass assignment.

```json
{"error":{"code":"PROJECT_ACCESS_DENIED","message":"No tienes autorización para acceder a este proyecto.","request_id":"uuid"}}
```

200/201 éxito, 400 entrada incorrecta, 401 sin sesión, 403 permiso, 404 recurso no visible cuando evitar enumeración, 409 conflicto, 422 validación, 429 límite, 500 error sanitizado. Control de concurrencia mediante versión esperada y conflicto 409. No mostrar trazas SQL.

## 16. F01-15 — CI/CD y migraciones

Rama main protegida; feature/phase-01-foundation; PR revisada antes de producción. Pipeline: instalación frozen-lockfile, lint, typecheck, unit, integración contra DB aislada, RLS/seguridad, escaneo secretos/dependencias, build, staging E2E, aprobación humana y despliegue autorizado. Configurar scripts reales `pnpm lint`, `pnpm typecheck`, `pnpm test`, `pnpm test:integration`, `pnpm test:security`, `pnpm test:e2e`, `pnpm build`. Registrar comandos/salidas/commit; no marcar checks omitidos como aprobados. Pruebas sin secretos PROD. Limitar permisos de workflows y fijar acciones a versiones confiables (preferiblemente SHA). No ejecutar código de PR no confiable con secretos de producción.

Migraciones: aplicar primero a DB vacía y staging, verificar datos y rollback/forward fix. Cambios destructivos requieren respaldo y aprobación específica. Rollback de frontend no garantiza compatibilidad DB. Registrar versión desplegada y migraciones aplicadas.

## 17. F01-16 — Respaldo y recuperación

Objetivos propuestos: RPO 24h, RTO 4h, copias diarias cifradas, retención 30 días; sujetos a plan contratado y prueba. Respaldar DB, objetos de Storage por separado, código, migraciones y configuración necesaria; secretos mediante procedimiento de recuperación seguro, no volcados sin cifrado. Verificar mecanismo de recuperación de identidad/Auth y dependencias del proveedor; no suponer que un dump SQL recupera todos los componentes. Restaurar en entorno aislado, comparar registros, verificar RLS, usuarios, auditoría, archivos y funcionamiento. Medir tiempo y pérdida real; si no se cumplen objetivos, registrar bloqueo y propuesta. Documentar responsables, frecuencia, ubicación, acceso, prueba y procedimiento de incidente en DISASTER_RECOVERY.md.

## 18. F01-17 — Matriz de aceptación

Cada prueba debe tener entorno, commit, precondiciones, pasos, resultado esperado/obtenido y evidencia sanitizada. Estados NOT_RUN, PASS, FAIL, BLOCKED; no convertir mocks o inspección de código en prueba de producción.

| ID | Caso | Resultado esperado |
|---|---|---|
| T01 | Usuario autorizado OAuth | Acceso real |
| T02 | Sin invitación | Denegado |
| T03 | Usuario suspendido con token previo | Denegado |
| T04 | Invitación caducada | Rechazada |
| T05 | Invitación reutilizada/concurrente | Solo una aceptación |
| T06 | Crear proyecto | Persistencia y auditoría |
| T07 | Editar proyecto | Validación, versión y auditoría |
| T08 | Archivar proyecto | Historial conservado |
| T09 | Acceso entre organizaciones | Denegado lectura/escritura |
| T10 | Proyecto no asignado | Denegado |
| T11 | Escalada de roles | Denegada |
| T12 | Actor manipulado | Ignorado/rechazado |
| T13 | API sin sesión | Denegada |
| T14 | Consulta directa Supabase | RLS efectiva |
| T15 | Cambio ilícito de organización/FK | Denegado |
| T16 | Modificar auditoría | Denegado |
| T17 | Eliminar/fabricar auditoría | Denegado |
| T18 | Fallo de auditoría obligatoria | Mutación revertida |
| T19 | Job exitoso | Completado y registrado |
| T20 | Job fallido | Error visible |
| T21 | Reintento | Backoff y límite |
| T22 | Dos workers | Una reclamación vigente |
| T23 | Reinicio/lease vencido | Recuperación; executor viejo no sobrescribe |
| T24 | Payload inválido | Rechazado |
| T25 | Módulo deshabilitado | Inaccesible incluso directo |
| T26 | Restauración respaldo | Integridad y tiempos medidos |
| T27 | Navegación móvil/teclado | Funcional |
| T28 | Build producción | Éxito |
| T29 | Secretos en repositorio/bundle/logs | Ninguno |
| T30 | Alta admin no autorizada | Denegada |
| T31 | Retirar último administrador | Denegado |
| T32 | Storage cruzado | Denegado |
| T33 | Edición concurrente | Conflicto controlado |
| T34 | Redirección OAuth manipulada | Denegada |
| T35 | Identidad, titular y privacidad repo | Verificados |
| T36 | Caché entre usuarios | Sin fuga |
| T37 | Exportación auditoría | Permisos, registro y CSV seguro |
| T38 | Worker deshabilitado | Estado real y sin enqueue inejecutable |
| T39 | Intento fallido de mutación | Evento separado cuando obligatorio |
| T40 | Aislamiento entornos | Sin credenciales/datos cruzados |

Objetivo: 100% pruebas críticas de seguridad/aislamiento y flujos E2E obligatorios aprobados; cero errores de build/tipado, cero secretos expuestos, cero vulnerabilidades críticas o altas explotables sin resolver; objetivo cobertura 80% servicios de dominio (sin sustituir pruebas reales). Registrar excepciones no críticas con responsable y aprobación. OAuth/staging/restauración no probados son bloqueos para PASS de producción.

Pruebas adicionales obligatorias del arquitecto:

| ID | Prueba | Resultado esperado |
|---|---|---|
| T41 | Identidad autorizada del arquitecto y MFA | Acceso verificado |
| T42 | Lectura y administración técnica de proyectos sin asignación individual dentro de SERECOLÓGICOS | Permitida según catálogo |
| T43 | Arquitecto accede a otra organización | Denegado |
| T44 | Arquitecto modifica, elimina o fabrica auditoría | Denegado por vías ordinarias |
| T45 | Arquitecto exporta auditoría de la organización | Permitido y registrado |
| T46 | Arquitecto intenta autoasignarse roles o aprobar pagos | Denegado |
| T47 | Arquitecto suspendido conserva token anterior | Acceso denegado |
| T48 | Verificación de accesos corporativos GitHub, Drive, entorno remoto, Supabase, Vercel y Google Cloud | Evidencias o bloqueo explícito |

## 19. F01-18 — Documentación y seguimiento

Entregables mínimos:
- README.md (instalación, scripts y arquitectura resumida), CLAUDE.md (reglas permanentes), SECURITY.md, CONTRIBUTING.md, CHANGELOG.md, ROADMAP.md.
- docs/architecture/{SYSTEM_ARCHITECTURE,DATABASE_SCHEMA,AUTHENTICATION,PERMISSIONS_MATRIX,AUDIT_ARCHITECTURE}.md.
- docs/decisions/ADR-001 a ADR-006 (monolito, DB, identidad, RLS, auditoría, cola). Cada ADR: estado, contexto, alternativas, decisión, consecuencias, riesgos, aprobador y fecha; propuesta no equivale a aprobación.
- docs/operations/{REMOTE_DEVELOPMENT,DEPLOYMENT,USER_ADMINISTRATION,SECRET_MANAGEMENT,DISASTER_RECOVERY}.md.
- docs/audit/{PHASE_01_REPOSITORY_INITIALIZATION,PHASE_01_SECURITY_AUDIT,PHASE_01_ACCEPTANCE_REPORT}.md.
- docs/progress/{IMPLEMENTATION_STATUS,REQUIREMENTS_TRACEABILITY,TEST_MATRIX,RISK_REGISTER,PHASE_01_COMPLETION_REPORT}.md.

Matriz trazabilidad: requirement ID, tarea, dependencia, archivos, estado, prueba, evidencia, responsable, blocker, siguiente acción. Estados TODO/IN_PROGRESS/BLOCKED/VERIFIED/APPROVED. Separar progreso técnico de aprobación humana. Actualizar tras cada bloque, sin inventar porcentajes. Mantener registro de decisiones pendientes, costes reales/autorizados y limitaciones.

## 20. Secuencia de ejecución y puertas de control

| Jornada orientativa | Trabajo | Puerta |
|---|---|---|
| 1 | Greenfield, titular, repo y documentación | G0: propiedad, Drive, entorno remoto y alcance verificados |
| 2 | Scaffold, arquitectura y migraciones | G1: build en DEV remoto y DB reproducible |
| 3 | OAuth y bootstrap | Identidad validada |
| 4 | Membresías, usuarios, RBAC | Flujos de usuario |
| 5 | RLS, aislamiento y auditoría transaccional | G2: pruebas críticas aprobadas |
| 6 | Proyectos y miembros | Primer flujo vertical completo |
| 7 | Dashboard, administración y auditoría UI | G3: E2E y móvil |
| 8 | Cola, worker de prueba y salud | Pruebas de recuperación |
| 9 | CI/CD, staging y respaldo | G4: restauración y seguridad |
| 10 | Autoauditoría, correcciones y entrega | G5: aceptación humana |

No tratar las jornadas como promesa de duración. Priorizar la primera sección vertical: usuario autorizado entra → consulta UBT → realiza modificación permitida → transacción persiste y audita → auditor autorizado consulta evidencia → usuario no autorizado intenta acceder y es rechazado. Implementar auditoría antes de habilitar mutaciones. No iniciar fase 02 sin aprobación.

## 21. Integraciones futuras

Knowledge Engine: identidad, alcance, trabajos, permisos documentales; Evidence Engine: recursos y eventos versionados; Project Engine: IDs, fases, miembros; Financial Engine: moneda/alcance; Agent Engine: identidad de servicio, permisos y cola; Reporting Engine: ejecución persistente y acceso; Industrial Engine: identificación estable de proyecto/activos. Google Drive: adaptador futuro con permisos separados de OAuth login. No implementar módulos futuros ni conceder scopes anticipados. Registrar contratos y limitaciones en arquitectura.

## 22. Costes, propiedad y decisiones pendientes

Usar Workspace existente; desarrollo remoto corporativo y recursos de bajo coste cuando sean compatibles con uso empresarial. No contratar planes ni ejecutar cargos sin autorización. No asumir gratuidad de Vercel/Supabase para producción. Verificar condiciones, límites, región, backups, logs, propiedad de cuentas y coste antes de despliegue real. IA deshabilitada, worker inicial en DEV remoto. Registrar coste real y estimado por servicio, moneda, límites y responsable; si no está confirmado, indicar pendiente, no inventar precios.

Pendientes de confirmación: propietario GitHub exacto, autorización para crear repo, dominio corporativo, administrador inicial, correo individual autorizado de Giovanny y concesión de sus permisos, titulares Supabase/Vercel/Google Cloud, región de datos, presupuesto, retención de auditoría, responsable de aceptación, política de MFA, plan de respaldo y canal de invitaciones. Continuar tareas independientes únicamente en DEV remoto autorizado si faltan accesos; no sustituir infraestructura corporativa por personal.

## 23. Definition of Done

PASS requiere: designación corporativa y accesos efectivos del CHIEF_ARCHITECT verificados, pruebas T41–T48 superadas, expediente Drive corporativo verificado, ejecución exclusivamente remota, repo privado verificado, código versionado y PR revisada, arquitectura documentada, entornos autorizados e independientes, migraciones reproducibles, OAuth real, roles/RLS probados, proyecto UBT inicial autorizado, UI funcional, auditoría transaccional, worker de prueba verificado, observabilidad, CI/CD, restauración comprobada, pruebas críticas aprobadas, documentación de mantenimiento y aprobación humana. Si producción no está autorizada o hay controles críticos sin probar, no otorgar PASS de producción. CONDITIONAL solo para aceptación limitada de entorno/alcance explícito, sin permitir datos reales mientras haya bloqueos críticos; FAIL si falla un requisito de seguridad o integridad. Registrar resultados técnicos y aprobación humana por separado.

Informe final: alcance, versión, URL/propietario verificados, commit/PR, entornos y despliegues reales, matriz requisitos, matriz pruebas, resultados de seguridad, capturas sin secretos, evidencias, incidencias, deuda, limitaciones, costes, decisiones pendientes, recomendaciones y evaluación PASS/CONDITIONAL/FAIL con justificación. No afirmar que infraestructura o cuentas existen antes de comprobarlas.

---
Fin del SPEC 01 v1.3. Este documento define requisitos objetivo; no acredita ninguna implementación ni creación de servicios. El prompt de aplicación se entrega por separado.
