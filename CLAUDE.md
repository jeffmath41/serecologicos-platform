# Reglas permanentes para agentes (SERECOLÓGICOS Platform)

1. Autoridad de alcance: `specs/01_PLATFORM_FOUNDATION_CLOUD_V1.3.md`. No avanzar a fases 02–11 sin aprobación.
2. Cloud-only: ejecutar solo en el entorno remoto autorizado. Nunca instalar ni almacenar código, secretos o datos en equipos personales.
3. Greenfield: no clonar, migrar ni modificar el repositorio anterior de la planta (`jeffmath41/serecologicos`), ni reutilizar sus credenciales, bases de datos o despliegues.
4. Seguridad: denegación por defecto, mínimo privilegio, RLS en toda tabla expuesta, acciones sensibles en servidor, nunca confiar en el actor enviado por el cliente. No usar service key para solicitudes humanas.
5. Auditoría transaccional antes de habilitar cualquier mutación empresarial. Auditoría append-only para roles ordinarios.
6. Sin datos inventados: ni avances, fechas, presupuestos, métricas ni porcentajes. La ausencia de información se muestra explícitamente.
7. Sin IA en Fase 01: no instalar librerías de IA ni consumir APIs de modelos. Sin RAG, ingestión Drive, agentes, Gantt, finanzas avanzadas, 3D, IoT ni control físico.
8. Secretos solo en gestores autorizados; nunca en commits, `NEXT_PUBLIC_*`, logs ni informes.
9. No desactivar pruebas, RLS ni controles para superar errores. No declarar PASS sin evidencia; estados NOT_RUN/PASS/FAIL/BLOCKED.
10. Gobernanza: Giovanny Guevara es Arquitecto Principal (rol CHIEF_ARCHITECT): alcance técnico integral dentro de la organización, lectura/exportación de auditoría, sin aprobación empresarial, autoescalada ni modificación de auditoría. Jeferson Martínez es interlocutor de propiedad. El agente no es titular de estos privilegios. El rol no se asigna por nombre ni email sin identidad verificada y aprobación corporativa.
11. No contratar servicios, enviar comunicaciones reales, desplegar a producción ni hacer cambios destructivos sin autorización específica.
12. Tras cada bloque, actualizar `docs/progress/IMPLEMENTATION_STATUS.md` con el formato de §9 del prompt de aplicación.
