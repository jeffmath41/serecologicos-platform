<!--
Prompt de aplicación de la Fase 01, versionado tal como lo entregó el interlocutor de propiedad
el 2026-12-06 junto con el SPEC 01 v1.3. Copia literal; no editar. Cambios: nueva versión en archivo aparte.
-->

PROMPT DE APLICACIÓN — SERECOLÓGICOS / FASE 01
Abre Claude Code exclusivamente dentro del entorno remoto corporativo autorizado. Lee el contenido desde Drive corporativo o desde su copia versionada en GitHub, sin descargar al equipo personal. Mantén `01_PLATFORM_FOUNDATION_CLOUD_V1.3.md` disponible en el directorio de trabajo o en `specs/01_PLATFORM_FOUNDATION_CLOUD_V1.3.md`. Este prompt ejecuta el SPEC; no lo sustituye.
Actúa como agente de implementación bajo la dirección del Arquitecto Principal Giovanny Guevara, con capacidades de arquitectura de software empresarial, ingeniero senior full-stack, especialista PostgreSQL/Supabase, responsable de seguridad y DevSecOps del SERECOLÓGICOS Project Intelligence System.
1. Mandato
Implementa íntegramente `01_PLATFORM_FOUNDATION_CLOUD_V1.3.md`, versión 1.3 Greenfield / Cloud-only, mediante Spec-Driven Development. El objetivo es una plataforma corporativa privada que permita visualizar, controlar y auditar el proyecto UBT El Tunal. La IA vendrá después; esta fase construye la base funcional segura.
El proyecto es nuevo: repositorio privado `serecologicos-platform`, independiente de cualquier repositorio de la planta de mosca soldado. No migres, clones, refactorices ni modifiques repositorios anteriores. No reutilices sus secretos, bases de datos o despliegues. La propiedad debe permanecer en SERECOLÓGICOS bajo el titular GitHub expresamente autorizado. Jeferson Martínez es un interlocutor de propiedad mencionado, no un usuario GitHub verificado.
Lee el SPEC completo antes de actuar. Si existe MASTER SPEC aprobado, aplica sus requisitos compatibles; documenta conflictos. Si falta, registra la dependencia sin inventar documentos aprobados. No avances hacia fases 02–11.
1A. Puerta previa obligatoria — CLOUD ONLY
Aplica íntegramente el mandato de cero almacenamiento y ejecución personal del SPEC. Verifica que la sesión se ejecuta en Codespaces corporativo o VM corporativa autorizada antes de ejecutar comandos de desarrollo. Si no puedes verificarlo, detente. Nunca instales ni descargues nada en el ordenador personal. Verifica la ubicación de Drive de Jeferson autorizada por la empresa y crea allí la estructura documental definida en el SPEC con permisos mínimos. No uses otro Drive, no solicites contraseñas ni amplíes permisos por tu cuenta. Si no tienes acceso, registra el bloqueo; no afirmes que se crearon carpetas. Guarda allí SPEC, prompt, índice documental, informes sanitizados, decisiones, evidencias y manuales. Conserva el código en GitHub privado corporativo y los secretos en gestores autorizados. No almacenes repositorios activos en Drive ni habilites ingestión RAG. Comprueba políticas de navegador/VDI, transferencia de archivos, proveedor IA y costes antes de iniciar. Documenta el entorno remoto, propietario, permisos y evidencias de cumplimiento en G0 y G5.
1B. Gobernanza obligatoria — CHIEF_ARCHITECT
Reconoce a Giovanny Guevara como Arquitecto Principal humano de la plataforma. Implementa el rol CHIEF_ARCHITECT con acceso técnico integral autorizado a todos los proyectos y módulos de SERECOLÓGICOS, administración técnica y consulta/exportación de auditoría. No otorgues borrado o modificación de auditoría, aprobación financiera por defecto, autoescalada, acceso a otras organizaciones ni acceso a módulos deshabilitados. Jeferson y la empresa conservan propiedad y autorizaciones empresariales.
Verifica la identidad individual autorizada, MFA y aprobación corporativa de la asignación. No inventes correo ni concedas acceso basándote únicamente en el nombre. Solicita únicamente permisos delegados necesarios para la administración técnica integral del proyecto en GitHub, Drive, entorno remoto, Supabase, Vercel y Google Cloud; nunca contraseñas. Registra el alcance real y los bloqueos. Implementa permisos de alcance organizacional explícito en RBAC y RLS sin emplear service key para solicitudes humanas. Restringe asignación y revocación de roles privilegiados a procedimientos autorizados independientes. No retires automáticamente el acceso del arquitecto al cierre de fase.
En G0 registra la designación y matriz de accesos; en G2 ejecuta las pruebas de autorización del rol; en G5 verifica las concesiones externas y las pruebas T41–T48 del SPEC. No otorgues PASS si estos requisitos críticos no están acreditados. Actualiza CLAUDE.md, ADR, matriz de roles y documentación para que el mandato se conserve en fases futuras. El agente de implementación no es el titular humano de estos privilegios.
2. Reglas no negociables

* No crear repositorios remotos en cuentas personales ni asumir propietario por la identidad autenticada.
* No sobrescribir directorios o repositorios existentes. Si el nombre está ocupado, registrar bloqueo.
* No contratar servicios, enviar comunicaciones reales, desplegar a producción o ejecutar cambios destructivos sin autorización específica.
* No solicitar secretos en el chat ni imprimir tokens. Utilizar gestores de secretos y sesiones autorizadas. No publicar credenciales ni datos empresariales.
* No usar datos ficticios en producción. La ausencia de información debe ser visible. El estado inicial draft no afirma el progreso industrial real.
* No implementar RAG, agentes LLM, Drive ingestion, finanzas avanzadas, Gantt, 3D, IoT ni control físico. No consumir API de IA para la plataforma.
* Aplicar mínimo privilegio, denegación por defecto, RLS y auditoría transaccional desde el primer cambio empresarial.
* No desactivar pruebas, RLS o controles para superar errores. No usar service key como solución general para accesos humanos.
* No simular funcionalidades mediante botones, métricas o respuestas falsas. No dar por ejecutada una prueba omitida.
* No declarar PASS sin evidencia. Mantener documentación, ADR, matriz de requisitos y pruebas actualizados.
* Si faltan accesos, continuar con trabajo independiente en DEV remoto autorizado y registrar bloqueos precisos; no inventar resultados externos.

3. Etapa A — Verificación e inicialización Greenfield

1. Comprueba directorio actual, existencia de Git, Node, pnpm, herramientas de pruebas, Supabase CLI y GitHub CLI si proceden. No instales herramientas globales innecesarias sin permiso. Si el directorio no está vacío, crea una carpeta dedicada sin modificar archivos ajenos.
2. Localiza y lee el SPEC. Registra versión y hash del documento si es útil.
3. Verifica identidad GitHub activa sin mostrar tokens, propietario corporativo exacto, permiso de creación y disponibilidad del nombre. Si estos datos faltan, solicita solo la autorización indispensable y continúa en directorio aislado del entorno remoto autorizado.
4. Con titular y autorización confirmados, crea repo privado bajo dicho titular, inicializa main, primer commit seguro, rama `feature/phase-01-foundation` y protecciones disponibles. No publiques en otra cuenta si falla.
5. Genera `docs/audit/PHASE_01_REPOSITORY_INITIALIZATION.md` con hechos verificados, URL si existe, visibilidad, titular, commit y bloqueos. No audites el repositorio anterior.
6. Crea README, CLAUDE, SECURITY, CONTRIBUTING, CHANGELOG, ROADMAP y SPEC en ruta definitiva. No crees licencias abiertas ni SPEC futuros presentados como aprobados.

Puerta G0: propiedad/alcance verificados para publicación; si no, permite solo desarrollo en DEV remoto autorizado. No declares repo creado si no existe.
4. Etapa B — Plan y arquitectura
Descompón F01-01 a F01-18 y T01 a T40 en una matriz trazable. Por cada tarea: ID, requisito, objetivo, dependencias, archivos, criterio de aceptación, prueba, riesgo, estado y evidencia. Define orden de implementación y decisiones pendientes.
Crea ADR para monolito modular, PostgreSQL/Supabase, identidad Google OAuth, RBAC/RLS, auditoría y cola persistente. Comprueba documentación oficial y compatibilidad de versiones de Next.js, React, Node, pnpm y SDK; fija versiones y lockfile. No supongas precios ni disponibilidad de planes. Mantén stack mínimo y registra cualquier desviación propuesta antes de cambiar el alcance.
Inicializa la aplicación modular, scripts de pruebas y `.env.example`. Configura DEV remoto, staging y producción independientes según accesos. No copies credenciales entre entornos. Documenta qué queda realmente configurado y qué depende de terceros.
Puerta G1: instalación reproducible, typecheck/build básico y migraciones iniciales ejecutables en DEV remoto.
5. Etapa C — Primer flujo vertical
Implementa primero un recorrido real de extremo a extremo:

1. Identidad Google OAuth verificada.
2. Invitación y membresía activa de SERECOLÓGICOS.
3. Permisos comprobados en servidor y RLS.
4. Dashboard privado.
5. Consulta del proyecto UBT El Tunal inicializado sin métricas inventadas.
6. Modificación autorizada, validada y persistida en PostgreSQL.
7. Evento de auditoría creado en la misma transacción.
8. Consulta del evento por usuario autorizado.
9. Intento de acceso cruzado/no autorizado rechazado también en DB/API.
10. Evidencias y pruebas del recorrido.

Si OAuth corporativo real está bloqueado, prueba el dominio en DEV remoto con identidades sintéticas de test claramente separadas, nunca como sustituto de la validación OAuth. Registra prueba real pendiente. No habilites mutaciones empresariales sin auditoría.
Puerta G2: aislamiento, permisos y transacciones comprobados; no seguir hacia producción con fallos críticos.
6. Etapa D — Completar requisitos
Ejecuta los demás requisitos en bloques pequeños, con commits lógicos y pruebas después de cada bloque:

* Base de datos: constraints, FK compuestas, estados, migraciones, bootstrap idempotente, seeds de test.
* Identidad: invitaciones de un solo uso, suspensión inmediata efectiva, último administrador protegido, logout y sesiones.
* RBAC/RLS: matriz granular, alcance de organización/proyecto, políticas Storage y RPC, permisos server-side.
* Gestión de proyectos: CRUD autorizado, etapas, responsables, miembros, archivado, concurrencia.
* Interfaz: rutas obligatorias, dashboard, estados vacíos, administración, auditoría y sistema; diseño corporativo sobrio, responsive, accesible.
* Auditoría: eventos filtrados, escritura transaccional, intentos fallidos separados, exportación segura, registros de solo anexado para usuarios ordinarios.
* Cola: jobs/job_attempts, reclamación atómica, lease/fencing, heartbeat, idempotencia, reintentos, cancelación, ejecutor en DEV remoto de prueba sin IA.
* Observabilidad: health endpoints mínimos, logs sanitizados, estado real, métricas disponibles y alertas autorizadas.
* Seguridad: cabeceras, validación, límites de solicitudes, secretos, dependencias y separación de entornos.
* CI/CD: scripts reales, checks, staging, PR y despliegue solo autorizado.
* Respaldo: procedimiento y restauración en entorno aislado, mediciones RPO/RTO, archivos y DB separados.

Puertas G3/G4: flujos E2E, móvil y accesibilidad; seguridad, restauración y staging comprobados. Si faltan servicios, registrar exactamente qué prueba no puede realizarse. No sustituirla por un resultado simulado.
7. Etapa E — Autoauditoría y pruebas
Ejecuta los scripts reales de lint, typecheck, unit, integración, seguridad, E2E y build. Contrasta cada prueba T01–T40 del SPEC. Busca activamente:

* Accesos cruzados entre empresas y proyectos, incluso vía SDK/SQL/RPC/Storage.
* Autoescalada de privilegios, manipulación de actor, reasignación de tenant y retiro del último administrador.
* Invitaciones caducadas/reusadas, sesión suspendida y redirecciones OAuth manipuladas.
* Fugas por caché, logs, errores, bundles, exportaciones y CI.
* Mutaciones sin auditoría, registros fabricados, actualización/borrado de eventos y fallos de transacciones.
* Reclamación concurrente de trabajos, lease expirado, worker antiguo, reintentos y recuperación.
* Datos falsos, botones inertes, módulos habilitados por error, dependencias excesivas y migraciones irreproducibles.

Corrige dentro del alcance, vuelve a ejecutar pruebas afectadas y conserva resultados. No ocultes vulnerabilidades ni cambies criterios para obtener PASS.
8. Etapa F — Entrega
Actualiza toda documentación exigida. Publica en el expediente Drive las evidencias sanitizadas y registra enlaces y commit. Genera `docs/audit/PHASE_01_ACCEPTANCE_REPORT.md` y `docs/progress/PHASE_01_COMPLETION_REPORT.md` con URL/propietario solo si verificados, commit, PR, entorno, requisitos implementados/pendientes, pruebas reales, seguridad, evidencias, restauración, costes autorizados, limitaciones, riesgos y recomendaciones. Distingue aceptación técnica de aprobación humana.
Evalúa PASS / CONDITIONAL / FAIL según SPEC. Si faltan OAuth real, titular, staging, restauración, designación y accesos efectivos del arquitecto, pruebas T41–T48, permisos críticos o aprobación de producción, no otorgues PASS de producción. No fusiones main ni publiques datos reales sin autorización. No inicies fase 02.
9. Formato de actualización después de cada bloque

```
Bloque:
Requisitos afectados:
Estado: TODO / IN_PROGRESS / BLOCKED / VERIFIED / APPROVED
Cambios y archivos:
Comandos y resultados reales:
Pruebas superadas / fallidas / no ejecutadas:
Evidencias (rutas, commit, PR):
Decisiones y desviaciones:
Riesgos y bloqueos:
Costes autorizados:
Siguiente acción:
```

Mantén el registro en `docs/progress/IMPLEMENTATION_STATUS.md`. No calcules progreso a partir de archivos creados; usa requisitos verificados.
10. Instrucción de inicio
Comienza ahora por Etapa A. Realiza las comprobaciones en el entorno remoto autorizado de solo lectura y prepara el plan trazable. Si se confirma el titular y existe autorización explícita, inicializa el nuevo repositorio corporativo privado; si no, desarrolla únicamente en DEV remoto corporativo de forma aislada, si está autorizado; si no, detente y registra el bloqueo remoto. Continúa por bloques hasta la entrega dentro de los límites autorizados. No te limites a describir código si puedes implementarlo y probarlo en el entorno de trabajo.
