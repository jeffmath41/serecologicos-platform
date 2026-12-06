# Changelog

Formato basado en Keep a Changelog. Versionado semántico.

## [Unreleased]
### Added
- Prompt de aplicación de la Fase 01 versionado en `specs/`. Límites de solicitudes por usuario en la base de datos y CSP con nonce por solicitud.
- Cierre de la Fase 01 en DEV: filtros y exportación de auditoría en la interfaz, configuración de organización auditada, matriz de roles, perfil, módulos por organización (los futuros no se pueden habilitar), pruebas de concurrencia de invitaciones, escaneo de secretos del bundle y de caché.
- Respaldo diario cifrado de staging, simulacro de recuperación y documentación de planes gratuitos.
- Cola persistente con worker de prueba, CI con Supabase local efímero y E2E.
- Documentación de arquitectura, gestión de secretos, auditoría de seguridad, informe de aceptación (CONDITIONAL, limitado a DEV) e informe de cierre.
- ADR-001 a ADR-006 (propuestos), scaffold Next.js 16.5 con TypeScript estricto, migración 0001 (organizaciones, perfiles, membresías, RBAC) con RLS deny-by-default, pruebas unitarias y SQL en DB DEV.
- Inicialización del repositorio: documentos base, SPEC 01 v1.3, registro de inicialización y matriz de trazabilidad.
