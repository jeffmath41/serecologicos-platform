-- SERECOLOGICOS Platform · Migration 0001 · Core organizations, identity and RBAC catalog.
-- RLS is enabled on every table and NO policies are defined yet: deny-by-default for
-- anon/authenticated until the G2 policy migration. DELETE is never granted.

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC;

-- Shared trigger to maintain updated_at.
CREATE OR REPLACE FUNCTION private.touch_updated_at() RETURNS trigger
LANGUAGE plpgsql SET search_path = '' AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END $$;

CREATE TABLE public.organizations (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name          text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 200),
  legal_name    text CHECK (legal_name IS NULL OR length(btrim(legal_name)) BETWEEN 1 AND 300),
  slug          text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' AND length(slug) <= 63),
  tax_id        text CHECK (tax_id IS NULL OR length(btrim(tax_id)) BETWEEN 1 AND 50),
  country_code  char(2) NOT NULL CHECK (country_code ~ '^[A-Z]{2}$'),
  timezone      text NOT NULL DEFAULT 'America/Bogota',
  currency      char(3) NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
  status        text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'suspended', 'archived')),
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.organization_settings (
  organization_id uuid PRIMARY KEY REFERENCES public.organizations(id) ON DELETE RESTRICT,
  settings        jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(settings) = 'object'),
  version         integer NOT NULL DEFAULT 1 CHECK (version > 0),
  updated_at      timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.profiles (
  id                 uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE RESTRICT,
  display_name       text NOT NULL CHECK (length(btrim(display_name)) BETWEEN 1 AND 200),
  email              text NOT NULL CHECK (email = lower(btrim(email)) AND position('@' in email) > 1),
  avatar_url         text CHECK (avatar_url IS NULL OR avatar_url ~ '^https://'),
  job_title          text CHECK (job_title IS NULL OR length(job_title) <= 200),
  preferred_language text NOT NULL DEFAULT 'es' CHECK (preferred_language IN ('es', 'en')),
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX profiles_email_key ON public.profiles (email);

CREATE TABLE public.organization_memberships (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE RESTRICT,
  user_id         uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  status          text NOT NULL DEFAULT 'invited' CHECK (status IN ('invited', 'active', 'suspended', 'revoked')),
  invited_by      uuid REFERENCES public.profiles(id) ON DELETE RESTRICT,
  joined_at       timestamptz,
  suspended_at    timestamptz,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT organization_memberships_org_user_key UNIQUE (organization_id, user_id),
  CONSTRAINT organization_memberships_org_id_key UNIQUE (organization_id, id),
  CONSTRAINT organization_memberships_active_joined CHECK (status <> 'active' OR joined_at IS NOT NULL),
  CONSTRAINT organization_memberships_suspended_at CHECK (status <> 'suspended' OR suspended_at IS NOT NULL)
);
CREATE INDEX organization_memberships_user_idx ON public.organization_memberships (user_id);
CREATE INDEX organization_memberships_invited_by_idx ON public.organization_memberships (invited_by);

-- Roles: global catalog (organization_id NULL) or organization-specific.
CREATE TABLE public.roles (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid REFERENCES public.organizations(id) ON DELETE RESTRICT,
  code            text NOT NULL CHECK (code ~ '^[A-Z][A-Z_]{1,62}$'),
  name            text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 200),
  status          text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'disabled')),
  is_privileged   boolean NOT NULL DEFAULT false,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX roles_global_code_key ON public.roles (code) WHERE organization_id IS NULL;
CREATE UNIQUE INDEX roles_org_code_key ON public.roles (organization_id, code) WHERE organization_id IS NOT NULL;

CREATE TABLE public.permissions (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code        text NOT NULL UNIQUE CHECK (code ~ '^[a-z]+(\.[a-z_]+)+$'),
  description text NOT NULL
);

CREATE TABLE public.role_permissions (
  role_id       uuid NOT NULL REFERENCES public.roles(id) ON DELETE RESTRICT,
  permission_id uuid NOT NULL REFERENCES public.permissions(id) ON DELETE RESTRICT,
  PRIMARY KEY (role_id, permission_id)
);
CREATE INDEX role_permissions_permission_idx ON public.role_permissions (permission_id);

CREATE TABLE public.membership_roles (
  organization_id uuid NOT NULL,
  membership_id   uuid NOT NULL,
  role_id         uuid NOT NULL REFERENCES public.roles(id) ON DELETE RESTRICT,
  assigned_by     uuid REFERENCES public.profiles(id) ON DELETE RESTRICT,
  created_at      timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (membership_id, role_id),
  -- Composite FK: the membership must belong to the same organization.
  FOREIGN KEY (organization_id, membership_id)
    REFERENCES public.organization_memberships (organization_id, id) ON DELETE RESTRICT
);
CREATE INDEX membership_roles_role_idx ON public.membership_roles (role_id);
CREATE INDEX membership_roles_org_idx ON public.membership_roles (organization_id);

-- Scope integrity: an organization-specific role can only be assigned within its organization.
CREATE OR REPLACE FUNCTION private.check_membership_role_scope() RETURNS trigger
LANGUAGE plpgsql SET search_path = '' AS $$
DECLARE
  role_org uuid;
BEGIN
  SELECT r.organization_id INTO role_org FROM public.roles r WHERE r.id = NEW.role_id;
  IF role_org IS NOT NULL AND role_org <> NEW.organization_id THEN
    RAISE EXCEPTION 'role belongs to another organization' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER membership_roles_scope
  BEFORE INSERT OR UPDATE ON public.membership_roles
  FOR EACH ROW EXECUTE FUNCTION private.check_membership_role_scope();

CREATE TRIGGER organizations_touch BEFORE UPDATE ON public.organizations
  FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER organization_settings_touch BEFORE UPDATE ON public.organization_settings
  FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER profiles_touch BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER organization_memberships_touch BEFORE UPDATE ON public.organization_memberships
  FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER roles_touch BEFORE UPDATE ON public.roles
  FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();

-- Deny by default: enable RLS everywhere and remove default grants.
ALTER TABLE public.organizations            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.organization_settings    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.organization_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.roles                    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.permissions              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.role_permissions         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.membership_roles         ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA private FROM PUBLIC;

-- Permission catalog (SPEC §9). Data, not secrets; identical in every environment.
INSERT INTO public.permissions (code, description) VALUES
  ('organization.read', 'Leer la organización'),
  ('organization.update', 'Actualizar la organización'),
  ('organization.scope.all_projects', 'Alcance explícito a todos los proyectos de la organización'),
  ('user.read', 'Listar usuarios de la organización'),
  ('user.invite', 'Invitar usuarios'),
  ('user.suspend', 'Suspender, revocar o reactivar usuarios'),
  ('role.assign', 'Asignar roles no privilegiados'),
  ('role.assign_privileged', 'Asignar roles privilegiados (requiere autorización independiente)'),
  ('project.read', 'Leer proyectos'),
  ('project.create', 'Crear proyectos'),
  ('project.update', 'Editar proyectos'),
  ('project.archive', 'Archivar proyectos'),
  ('project.members.manage', 'Gestionar miembros del proyecto'),
  ('audit.read', 'Consultar auditoría'),
  ('audit.export', 'Exportar auditoría'),
  ('job.read', 'Consultar trabajos de sistema'),
  ('job.retry', 'Reintentar trabajos'),
  ('job.cancel', 'Cancelar trabajos'),
  ('settings.read', 'Leer configuración técnica'),
  ('settings.update', 'Actualizar configuración técnica');

INSERT INTO public.roles (organization_id, code, name, is_privileged) VALUES
  (NULL, 'CHIEF_ARCHITECT', 'Arquitecto Principal', true),
  (NULL, 'ORG_ADMIN', 'Administrador de organización', true),
  (NULL, 'EXECUTIVE', 'Gerencia', false),
  (NULL, 'PROJECT_MANAGER', 'Director de proyecto', false),
  (NULL, 'ENGINEER', 'Ingeniero', false),
  (NULL, 'FINANCE', 'Finanzas', false),
  (NULL, 'PROCUREMENT', 'Compras', false),
  (NULL, 'OPERATOR', 'Operación', false),
  (NULL, 'AUDITOR', 'Auditor', false),
  (NULL, 'VIEWER', 'Consulta', false);
