-- SERECOLOGICOS Platform · Migration 0002 · Projects, invitations, audit, security events,
-- role→permission matrix, RLS policies and audited mutation RPCs (ADR-004, ADR-005).
--
-- Model: authenticated users get SELECT through RLS policies only. They never get direct
-- INSERT/UPDATE/DELETE on business tables: every mutation goes through a SECURITY DEFINER
-- RPC that derives the actor from auth.uid(), checks permissions and writes audit_events
-- in the same transaction. Denied attempts return an error object (no exception) so that
-- the security_events row is committed while nothing else changes.

------------------------------------------------------------------------------------------
-- Tables
------------------------------------------------------------------------------------------

CREATE TABLE public.projects (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id    uuid NOT NULL REFERENCES public.organizations(id) ON DELETE RESTRICT,
  code               text NOT NULL CHECK (code ~ '^[A-Z0-9]+(-[A-Z0-9]+)*$' AND length(code) <= 40),
  name               text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 200),
  description        text CHECK (description IS NULL OR length(description) <= 5000),
  location           text CHECK (location IS NULL OR length(location) <= 300),
  project_type       text NOT NULL CHECK (project_type ~ '^[a-z_]{1,60}$'),
  lifecycle_status   text NOT NULL DEFAULT 'draft' CHECK (lifecycle_status IN (
                       'draft', 'planning', 'engineering', 'construction', 'commissioning',
                       'operational', 'on_hold', 'completed', 'cancelled', 'archived')),
  planned_start_date date,
  planned_end_date   date,
  actual_start_date  date,
  actual_end_date    date,
  manager_user_id    uuid REFERENCES public.profiles(id) ON DELETE RESTRICT,
  created_by         uuid REFERENCES public.profiles(id) ON DELETE RESTRICT,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  archived_at        timestamptz,
  version            integer NOT NULL DEFAULT 1 CHECK (version > 0),
  CONSTRAINT projects_org_code_key UNIQUE (organization_id, code),
  CONSTRAINT projects_org_id_key UNIQUE (organization_id, id),
  CONSTRAINT projects_planned_range CHECK (planned_end_date IS NULL OR planned_start_date IS NULL OR planned_end_date >= planned_start_date),
  CONSTRAINT projects_actual_range CHECK (actual_end_date IS NULL OR actual_start_date IS NULL OR actual_end_date >= actual_start_date),
  CONSTRAINT projects_archived_consistency CHECK ((lifecycle_status = 'archived') = (archived_at IS NOT NULL))
);
CREATE INDEX projects_manager_idx ON public.projects (manager_user_id);
CREATE INDEX projects_created_by_idx ON public.projects (created_by);

CREATE TABLE public.project_members (
  organization_id uuid NOT NULL,
  project_id      uuid NOT NULL,
  membership_id   uuid NOT NULL,
  status          text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'removed')),
  assigned_by     uuid REFERENCES public.profiles(id) ON DELETE RESTRICT,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (project_id, membership_id),
  FOREIGN KEY (organization_id, project_id) REFERENCES public.projects (organization_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (organization_id, membership_id) REFERENCES public.organization_memberships (organization_id, id) ON DELETE RESTRICT
);
CREATE INDEX project_members_membership_idx ON public.project_members (membership_id);
CREATE INDEX project_members_org_project_idx ON public.project_members (organization_id, project_id);

CREATE TABLE public.project_phases (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  project_id      uuid NOT NULL,
  code            text NOT NULL CHECK (code ~ '^[a-z_]{1,60}$'),
  name            text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 200),
  sequence        integer NOT NULL CHECK (sequence > 0),
  status          text NOT NULL DEFAULT 'proposed_unvalidated'
                  CHECK (status IN ('proposed_unvalidated', 'validated', 'in_progress', 'completed', 'cancelled')),
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT project_phases_project_code_key UNIQUE (project_id, code),
  FOREIGN KEY (organization_id, project_id) REFERENCES public.projects (organization_id, id) ON DELETE RESTRICT
);
CREATE INDEX project_phases_org_project_idx ON public.project_phases (organization_id, project_id);

CREATE TABLE public.invitations (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE RESTRICT,
  email           text NOT NULL CHECK (email = lower(btrim(email)) AND position('@' in email) > 1),
  role_id         uuid NOT NULL REFERENCES public.roles(id) ON DELETE RESTRICT,
  token_hash      bytea NOT NULL UNIQUE CHECK (length(token_hash) = 32),
  expires_at      timestamptz NOT NULL,
  status          text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'expired', 'revoked')),
  invited_by      uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  accepted_by     uuid REFERENCES public.profiles(id) ON DELETE RESTRICT,
  accepted_at     timestamptz,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT invitations_accepted_consistency CHECK ((status = 'accepted') = (accepted_at IS NOT NULL AND accepted_by IS NOT NULL))
);
CREATE UNIQUE INDEX invitations_one_pending_per_email ON public.invitations (organization_id, email) WHERE status = 'pending';
CREATE INDEX invitations_role_idx ON public.invitations (role_id);
CREATE INDEX invitations_invited_by_idx ON public.invitations (invited_by);
CREATE INDEX invitations_accepted_by_idx ON public.invitations (accepted_by);

CREATE TABLE public.audit_events (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE RESTRICT,
  project_id      uuid,
  actor_type      text NOT NULL CHECK (actor_type IN ('user', 'system', 'agent')),
  actor_id        uuid,
  action          text NOT NULL CHECK (action ~ '^[A-Z]+\.[A-Z_]+$'),
  resource_type   text NOT NULL,
  resource_id     uuid,
  before_data     jsonb,
  after_data      jsonb,
  reason          text CHECK (reason IS NULL OR length(reason) <= 1000),
  correlation_id  uuid NOT NULL DEFAULT gen_random_uuid(),
  request_id      uuid,
  source          text NOT NULL DEFAULT 'rpc',
  created_at      timestamptz NOT NULL DEFAULT clock_timestamp(),
  schema_version  integer NOT NULL DEFAULT 1,
  FOREIGN KEY (organization_id, project_id) REFERENCES public.projects (organization_id, id) ON DELETE RESTRICT
);
CREATE INDEX audit_events_org_created_idx ON public.audit_events (organization_id, created_at DESC);
CREATE INDEX audit_events_project_created_idx ON public.audit_events (project_id, created_at DESC);
CREATE INDEX audit_events_actor_idx ON public.audit_events (actor_id);
CREATE INDEX audit_events_action_idx ON public.audit_events (action);

CREATE TABLE public.security_events (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id   uuid REFERENCES public.organizations(id) ON DELETE RESTRICT,
  actor_id          uuid,
  action            text NOT NULL,
  result            text NOT NULL CHECK (result IN ('denied', 'allowed', 'error')),
  sanitized_details jsonb NOT NULL DEFAULT '{}'::jsonb,
  request_id        uuid,
  created_at        timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX security_events_org_created_idx ON public.security_events (organization_id, created_at DESC);

CREATE TRIGGER projects_touch BEFORE UPDATE ON public.projects FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER project_members_touch BEFORE UPDATE ON public.project_members FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER project_phases_touch BEFORE UPDATE ON public.project_phases FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER invitations_touch BEFORE UPDATE ON public.invitations FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();

-- Append-only guard. Owners can still disable triggers; immutability is not claimed against DB owners.
CREATE OR REPLACE FUNCTION private.reject_modification() RETURNS trigger
LANGUAGE plpgsql SET search_path = '' AS $$
BEGIN
  RAISE EXCEPTION '% is append-only', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;
CREATE TRIGGER audit_events_append_only BEFORE UPDATE OR DELETE ON public.audit_events
  FOR EACH ROW EXECUTE FUNCTION private.reject_modification();
CREATE TRIGGER audit_events_no_truncate BEFORE TRUNCATE ON public.audit_events
  FOR EACH STATEMENT EXECUTE FUNCTION private.reject_modification();
CREATE TRIGGER security_events_append_only BEFORE UPDATE OR DELETE ON public.security_events
  FOR EACH ROW EXECUTE FUNCTION private.reject_modification();
CREATE TRIGGER security_events_no_truncate BEFORE TRUNCATE ON public.security_events
  FOR EACH STATEMENT EXECUTE FUNCTION private.reject_modification();

-- Project manager must be an active member of the same organization.
CREATE OR REPLACE FUNCTION private.check_project_manager() RETURNS trigger
LANGUAGE plpgsql SET search_path = '' AS $$
BEGIN
  IF NEW.manager_user_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.organization_memberships m
    WHERE m.organization_id = NEW.organization_id AND m.user_id = NEW.manager_user_id AND m.status = 'active'
  ) THEN
    RAISE EXCEPTION 'manager must be an active member of the organization' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER projects_manager_scope BEFORE INSERT OR UPDATE OF manager_user_id, organization_id ON public.projects
  FOR EACH ROW EXECUTE FUNCTION private.check_project_manager();

-- Tenant column is immutable once written.
CREATE OR REPLACE FUNCTION private.reject_tenant_change() RETURNS trigger
LANGUAGE plpgsql SET search_path = '' AS $$
BEGIN
  IF NEW.organization_id IS DISTINCT FROM OLD.organization_id THEN
    RAISE EXCEPTION 'organization_id is immutable' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER projects_tenant_immutable BEFORE UPDATE ON public.projects FOR EACH ROW EXECUTE FUNCTION private.reject_tenant_change();
CREATE TRIGGER memberships_tenant_immutable BEFORE UPDATE ON public.organization_memberships FOR EACH ROW EXECUTE FUNCTION private.reject_tenant_change();
CREATE TRIGGER invitations_tenant_immutable BEFORE UPDATE ON public.invitations FOR EACH ROW EXECUTE FUNCTION private.reject_tenant_change();

ALTER TABLE public.projects        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_phases  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.invitations     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_events    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.security_events ENABLE ROW LEVEL SECURITY;

------------------------------------------------------------------------------------------
-- Role → permission matrix (SPEC §9). CHIEF_ARCHITECT: technical admin with explicit
-- org-wide scope; no privileged role assignment, no business approval, no audit writes.
------------------------------------------------------------------------------------------

INSERT INTO public.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM public.roles r
JOIN public.permissions p ON p.code = ANY (CASE r.code
  WHEN 'ORG_ADMIN' THEN ARRAY[
    'organization.read','organization.update','organization.scope.all_projects',
    'user.read','user.invite','user.suspend','role.assign','role.assign_privileged',
    'project.read','project.create','project.update','project.archive','project.members.manage',
    'audit.read','job.read','job.retry','job.cancel','settings.read','settings.update']
  WHEN 'CHIEF_ARCHITECT' THEN ARRAY[
    'organization.read','organization.update','organization.scope.all_projects',
    'user.read','user.invite','user.suspend','role.assign',
    'project.read','project.create','project.update','project.archive','project.members.manage',
    'audit.read','audit.export','job.read','job.retry','job.cancel','settings.read','settings.update']
  WHEN 'EXECUTIVE' THEN ARRAY[
    'organization.read','user.read','project.read','project.create','project.update',
    'project.archive','project.members.manage','audit.read','job.read','settings.read']
  WHEN 'PROJECT_MANAGER' THEN ARRAY[
    'organization.read','user.read','project.read','project.update','project.members.manage','audit.read']
  WHEN 'AUDITOR' THEN ARRAY['organization.read','user.read','project.read','audit.read','audit.export','job.read']
  ELSE ARRAY['organization.read','project.read']  -- ENGINEER, FINANCE, PROCUREMENT, OPERATOR, VIEWER
END)
WHERE r.organization_id IS NULL;

------------------------------------------------------------------------------------------
-- Authorization helpers (always evaluate the caller, never a supplied user id)
------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION private.has_permission(p_org uuid, p_permission text) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.organization_memberships m
    JOIN public.organizations o ON o.id = m.organization_id AND o.status = 'active'
    JOIN public.membership_roles mr ON mr.membership_id = m.id AND mr.organization_id = m.organization_id
    JOIN public.roles r ON r.id = mr.role_id AND r.status = 'active'
    JOIN public.role_permissions rp ON rp.role_id = r.id
    JOIN public.permissions p ON p.id = rp.permission_id
    WHERE m.organization_id = p_org
      AND m.user_id = auth.uid()
      AND m.status = 'active'
      AND p.code = p_permission
  )
$$;

CREATE OR REPLACE FUNCTION private.can_access_project(p_org uuid, p_project uuid, p_permission text) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT private.has_permission(p_org, p_permission)
     AND (
       private.has_permission(p_org, 'organization.scope.all_projects')
       OR EXISTS (
         SELECT 1
         FROM public.project_members pm
         JOIN public.organization_memberships m ON m.id = pm.membership_id
         WHERE pm.organization_id = p_org AND pm.project_id = p_project
           AND pm.status = 'active' AND m.user_id = auth.uid() AND m.status = 'active'
       )
     )
$$;

CREATE OR REPLACE FUNCTION private.is_active_member(p_org uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.organization_memberships m
    JOIN public.organizations o ON o.id = m.organization_id AND o.status = 'active'
    WHERE m.organization_id = p_org AND m.user_id = auth.uid() AND m.status = 'active'
  )
$$;

GRANT USAGE ON SCHEMA private TO authenticated;
GRANT EXECUTE ON FUNCTION private.has_permission(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.can_access_project(uuid, uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.is_active_member(uuid) TO authenticated;

------------------------------------------------------------------------------------------
-- RLS policies (SELECT only; no INSERT/UPDATE/DELETE grants for anon/authenticated)
------------------------------------------------------------------------------------------

CREATE POLICY organizations_select ON public.organizations FOR SELECT TO authenticated
  USING (private.has_permission(id, 'organization.read'));
CREATE POLICY organization_settings_select ON public.organization_settings FOR SELECT TO authenticated
  USING (private.has_permission(organization_id, 'settings.read'));
CREATE POLICY profiles_select ON public.profiles FOR SELECT TO authenticated
  USING (
    id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.organization_memberships m
      WHERE m.user_id = profiles.id AND private.has_permission(m.organization_id, 'user.read')
    )
  );
CREATE POLICY memberships_select ON public.organization_memberships FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR private.has_permission(organization_id, 'user.read'));
CREATE POLICY roles_select ON public.roles FOR SELECT TO authenticated
  USING (organization_id IS NULL OR private.is_active_member(organization_id));
CREATE POLICY permissions_select ON public.permissions FOR SELECT TO authenticated USING (true);
CREATE POLICY role_permissions_select ON public.role_permissions FOR SELECT TO authenticated USING (true);
CREATE POLICY membership_roles_select ON public.membership_roles FOR SELECT TO authenticated
  USING (
    private.has_permission(organization_id, 'user.read')
    OR EXISTS (SELECT 1 FROM public.organization_memberships m WHERE m.id = membership_id AND m.user_id = auth.uid())
  );
CREATE POLICY projects_select ON public.projects FOR SELECT TO authenticated
  USING (private.can_access_project(organization_id, id, 'project.read'));
CREATE POLICY project_members_select ON public.project_members FOR SELECT TO authenticated
  USING (private.can_access_project(organization_id, project_id, 'project.read'));
CREATE POLICY project_phases_select ON public.project_phases FOR SELECT TO authenticated
  USING (private.can_access_project(organization_id, project_id, 'project.read'));
CREATE POLICY invitations_select ON public.invitations FOR SELECT TO authenticated
  USING (private.has_permission(organization_id, 'user.invite'));
CREATE POLICY audit_events_select ON public.audit_events FOR SELECT TO authenticated
  USING (
    CASE WHEN project_id IS NULL
      THEN private.has_permission(organization_id, 'audit.read')
           AND private.has_permission(organization_id, 'organization.scope.all_projects')
      ELSE private.can_access_project(organization_id, project_id, 'audit.read')
    END
  );
CREATE POLICY security_events_select ON public.security_events FOR SELECT TO authenticated
  USING (
    organization_id IS NOT NULL
    AND private.has_permission(organization_id, 'audit.read')
    AND private.has_permission(organization_id, 'organization.scope.all_projects')
  );

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO authenticated;
-- Invitation token hashes are never readable by API clients.
REVOKE SELECT ON public.invitations FROM authenticated;
GRANT SELECT (id, organization_id, email, role_id, expires_at, status, invited_by, accepted_by, accepted_at, created_at, updated_at)
  ON public.invitations TO authenticated;

------------------------------------------------------------------------------------------
-- Internal helpers for RPCs
------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION private.audit(
  p_org uuid, p_project uuid, p_action text, p_resource_type text, p_resource_id uuid,
  p_before jsonb, p_after jsonb, p_reason text, p_request_id uuid
) RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = '' AS $$
  INSERT INTO public.audit_events (organization_id, project_id, actor_type, actor_id, action,
    resource_type, resource_id, before_data, after_data, reason, request_id)
  VALUES (p_org, p_project, 'user', auth.uid(), p_action, p_resource_type, p_resource_id,
    p_before, p_after, p_reason, p_request_id)
$$;

-- Records a denied attempt and returns the API error object. Callers must RETURN it
-- (not raise) so the security event survives.
CREATE OR REPLACE FUNCTION private.deny(p_org uuid, p_action text, p_code text, p_details jsonb, p_request_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  INSERT INTO public.security_events (organization_id, actor_id, action, result, sanitized_details, request_id)
  VALUES (
    CASE WHEN EXISTS (SELECT 1 FROM public.organizations WHERE id = p_org) THEN p_org END,
    auth.uid(), 'SECURITY.PERMISSION_DENIED', 'denied',
    jsonb_build_object('attempted', p_action, 'code', p_code) || coalesce(p_details, '{}'::jsonb),
    p_request_id);
  RETURN jsonb_build_object('ok', false, 'error', jsonb_build_object('code', p_code));
END $$;

CREATE OR REPLACE FUNCTION private.ok(p_data jsonb) RETURNS jsonb
LANGUAGE sql IMMUTABLE AS $$ SELECT jsonb_build_object('ok', true, 'data', p_data) $$;

CREATE OR REPLACE FUNCTION private.fail(p_code text) RETURNS jsonb
LANGUAGE sql IMMUTABLE AS $$ SELECT jsonb_build_object('ok', false, 'error', jsonb_build_object('code', p_code)) $$;

CREATE OR REPLACE FUNCTION private.project_snapshot(p public.projects) RETURNS jsonb
LANGUAGE sql IMMUTABLE AS $$
  SELECT jsonb_build_object(
    'code', p.code, 'name', p.name, 'description', p.description, 'location', p.location,
    'project_type', p.project_type, 'lifecycle_status', p.lifecycle_status,
    'planned_start_date', p.planned_start_date, 'planned_end_date', p.planned_end_date,
    'actual_start_date', p.actual_start_date, 'actual_end_date', p.actual_end_date,
    'manager_user_id', p.manager_user_id, 'archived_at', p.archived_at, 'version', p.version)
$$;

CREATE OR REPLACE FUNCTION private.allowed_transition(p_from text, p_to text) RETURNS boolean
LANGUAGE sql IMMUTABLE AS $$
  SELECT (p_from, p_to) IN (
    ('draft','planning'), ('draft','on_hold'), ('draft','cancelled'),
    ('planning','engineering'), ('planning','on_hold'), ('planning','cancelled'),
    ('engineering','construction'), ('engineering','on_hold'), ('engineering','cancelled'),
    ('construction','commissioning'), ('construction','on_hold'), ('construction','cancelled'),
    ('commissioning','operational'), ('commissioning','on_hold'), ('commissioning','cancelled'),
    ('operational','completed'), ('operational','on_hold'),
    ('on_hold','planning'), ('on_hold','engineering'), ('on_hold','construction'),
    ('on_hold','commissioning'), ('on_hold','operational'), ('on_hold','cancelled')
  )
$$;

-- Count of active ORG_ADMIN memberships in an organization.
CREATE OR REPLACE FUNCTION private.active_admin_count(p_org uuid) RETURNS integer
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT count(DISTINCT m.id)::integer
  FROM public.organization_memberships m
  JOIN public.membership_roles mr ON mr.membership_id = m.id
  JOIN public.roles r ON r.id = mr.role_id AND r.code = 'ORG_ADMIN' AND r.organization_id IS NULL
  WHERE m.organization_id = p_org AND m.status = 'active'
$$;

------------------------------------------------------------------------------------------
-- Project RPCs
------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.create_project(
  p_organization_id uuid, p_code text, p_name text, p_project_type text,
  p_description text DEFAULT NULL, p_location text DEFAULT NULL, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_project public.projects;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF NOT private.has_permission(p_organization_id, 'project.create') THEN
    RETURN private.deny(p_organization_id, 'PROJECT.CREATE', 'PROJECT_ACCESS_DENIED', NULL, p_request_id);
  END IF;
  BEGIN
    INSERT INTO public.projects (organization_id, code, name, project_type, description, location, created_by)
    VALUES (p_organization_id, upper(btrim(p_code)), btrim(p_name), p_project_type, p_description, p_location, auth.uid())
    RETURNING * INTO v_project;
  EXCEPTION
    WHEN unique_violation THEN RETURN private.fail('PROJECT_CODE_CONFLICT');
    WHEN check_violation THEN RETURN private.fail('VALIDATION_FAILED');
  END;
  PERFORM private.audit(p_organization_id, v_project.id, 'PROJECT.CREATED', 'project', v_project.id,
    NULL, private.project_snapshot(v_project), NULL, p_request_id);
  RETURN private.ok(jsonb_build_object('id', v_project.id, 'version', v_project.version));
END $$;

-- Only explicitly allowed keys may be changed (no mass assignment). Status changes and
-- archiving use their own RPCs.
CREATE OR REPLACE FUNCTION public.update_project(
  p_project_id uuid, p_expected_version integer, p_changes jsonb, p_reason text DEFAULT NULL, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_allowed constant text[] := ARRAY['name','description','location','project_type',
    'planned_start_date','planned_end_date','actual_start_date','actual_end_date','manager_user_id'];
  v_key text;
  v_old public.projects;
  v_new public.projects;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF p_changes IS NULL OR jsonb_typeof(p_changes) <> 'object' OR p_changes = '{}'::jsonb THEN
    RETURN private.fail('VALIDATION_FAILED');
  END IF;
  FOR v_key IN SELECT jsonb_object_keys(p_changes) LOOP
    IF NOT v_key = ANY (v_allowed) THEN RETURN private.fail('FIELD_NOT_ALLOWED'); END IF;
  END LOOP;

  SELECT * INTO v_old FROM public.projects WHERE id = p_project_id FOR UPDATE;
  IF NOT FOUND OR NOT private.can_access_project(v_old.organization_id, v_old.id, 'project.read') THEN
    RETURN private.deny(v_old.organization_id, 'PROJECT.UPDATE', 'NOT_FOUND', jsonb_build_object('project_id', p_project_id), p_request_id);
  END IF;
  IF NOT private.can_access_project(v_old.organization_id, v_old.id, 'project.update') THEN
    RETURN private.deny(v_old.organization_id, 'PROJECT.UPDATE', 'PROJECT_ACCESS_DENIED', jsonb_build_object('project_id', p_project_id), p_request_id);
  END IF;
  IF v_old.lifecycle_status = 'archived' THEN RETURN private.fail('PROJECT_ARCHIVED'); END IF;
  IF v_old.version <> p_expected_version THEN RETURN private.fail('VERSION_CONFLICT'); END IF;

  BEGIN
    UPDATE public.projects p SET
      name               = CASE WHEN p_changes ? 'name' THEN btrim(p_changes->>'name') ELSE p.name END,
      description        = CASE WHEN p_changes ? 'description' THEN p_changes->>'description' ELSE p.description END,
      location           = CASE WHEN p_changes ? 'location' THEN p_changes->>'location' ELSE p.location END,
      project_type       = CASE WHEN p_changes ? 'project_type' THEN p_changes->>'project_type' ELSE p.project_type END,
      planned_start_date = CASE WHEN p_changes ? 'planned_start_date' THEN (p_changes->>'planned_start_date')::date ELSE p.planned_start_date END,
      planned_end_date   = CASE WHEN p_changes ? 'planned_end_date' THEN (p_changes->>'planned_end_date')::date ELSE p.planned_end_date END,
      actual_start_date  = CASE WHEN p_changes ? 'actual_start_date' THEN (p_changes->>'actual_start_date')::date ELSE p.actual_start_date END,
      actual_end_date    = CASE WHEN p_changes ? 'actual_end_date' THEN (p_changes->>'actual_end_date')::date ELSE p.actual_end_date END,
      manager_user_id    = CASE WHEN p_changes ? 'manager_user_id' THEN (p_changes->>'manager_user_id')::uuid ELSE p.manager_user_id END,
      version            = p.version + 1
    WHERE p.id = p_project_id
    RETURNING * INTO v_new;
  EXCEPTION
    WHEN check_violation OR not_null_violation OR invalid_datetime_format OR datetime_field_overflow
      OR invalid_text_representation OR foreign_key_violation THEN
      RETURN private.fail('VALIDATION_FAILED');
  END;

  PERFORM private.audit(v_new.organization_id, v_new.id, 'PROJECT.UPDATED', 'project', v_new.id,
    private.project_snapshot(v_old), private.project_snapshot(v_new), p_reason, p_request_id);
  RETURN private.ok(jsonb_build_object('id', v_new.id, 'version', v_new.version));
END $$;

CREATE OR REPLACE FUNCTION public.change_project_status(
  p_project_id uuid, p_expected_version integer, p_new_status text, p_reason text, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_old public.projects;
  v_new public.projects;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF p_reason IS NULL OR length(btrim(p_reason)) < 5 THEN RETURN private.fail('REASON_REQUIRED'); END IF;
  SELECT * INTO v_old FROM public.projects WHERE id = p_project_id FOR UPDATE;
  IF NOT FOUND OR NOT private.can_access_project(v_old.organization_id, v_old.id, 'project.read') THEN
    RETURN private.deny(v_old.organization_id, 'PROJECT.STATUS_CHANGE', 'NOT_FOUND', jsonb_build_object('project_id', p_project_id), p_request_id);
  END IF;
  IF NOT private.can_access_project(v_old.organization_id, v_old.id, 'project.update') THEN
    RETURN private.deny(v_old.organization_id, 'PROJECT.STATUS_CHANGE', 'PROJECT_ACCESS_DENIED', jsonb_build_object('project_id', p_project_id), p_request_id);
  END IF;
  IF v_old.version <> p_expected_version THEN RETURN private.fail('VERSION_CONFLICT'); END IF;
  IF NOT private.allowed_transition(v_old.lifecycle_status, p_new_status) THEN
    RETURN private.fail('INVALID_TRANSITION');
  END IF;

  UPDATE public.projects SET lifecycle_status = p_new_status, version = version + 1
  WHERE id = p_project_id RETURNING * INTO v_new;

  PERFORM private.audit(v_new.organization_id, v_new.id, 'PROJECT.STATUS_CHANGED', 'project', v_new.id,
    jsonb_build_object('lifecycle_status', v_old.lifecycle_status),
    jsonb_build_object('lifecycle_status', v_new.lifecycle_status), btrim(p_reason), p_request_id);
  RETURN private.ok(jsonb_build_object('id', v_new.id, 'version', v_new.version, 'lifecycle_status', v_new.lifecycle_status));
END $$;

CREATE OR REPLACE FUNCTION public.archive_project(
  p_project_id uuid, p_expected_version integer, p_reason text, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_old public.projects;
  v_new public.projects;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF p_reason IS NULL OR length(btrim(p_reason)) < 5 THEN RETURN private.fail('REASON_REQUIRED'); END IF;
  SELECT * INTO v_old FROM public.projects WHERE id = p_project_id FOR UPDATE;
  IF NOT FOUND OR NOT private.can_access_project(v_old.organization_id, v_old.id, 'project.read') THEN
    RETURN private.deny(v_old.organization_id, 'PROJECT.ARCHIVE', 'NOT_FOUND', jsonb_build_object('project_id', p_project_id), p_request_id);
  END IF;
  IF NOT private.can_access_project(v_old.organization_id, v_old.id, 'project.archive') THEN
    RETURN private.deny(v_old.organization_id, 'PROJECT.ARCHIVE', 'PROJECT_ACCESS_DENIED', jsonb_build_object('project_id', p_project_id), p_request_id);
  END IF;
  IF v_old.lifecycle_status = 'archived' THEN RETURN private.fail('PROJECT_ARCHIVED'); END IF;
  IF v_old.version <> p_expected_version THEN RETURN private.fail('VERSION_CONFLICT'); END IF;

  UPDATE public.projects SET lifecycle_status = 'archived', archived_at = now(), version = version + 1
  WHERE id = p_project_id RETURNING * INTO v_new;

  PERFORM private.audit(v_new.organization_id, v_new.id, 'PROJECT.ARCHIVED', 'project', v_new.id,
    private.project_snapshot(v_old), private.project_snapshot(v_new), btrim(p_reason), p_request_id);
  RETURN private.ok(jsonb_build_object('id', v_new.id, 'version', v_new.version));
END $$;

CREATE OR REPLACE FUNCTION public.set_project_member(
  p_project_id uuid, p_membership_id uuid, p_active boolean, p_reason text DEFAULT NULL, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_project public.projects;
  v_status text := CASE WHEN p_active THEN 'active' ELSE 'removed' END;
  v_prev text;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  SELECT * INTO v_project FROM public.projects WHERE id = p_project_id FOR UPDATE;
  IF NOT FOUND OR NOT private.can_access_project(v_project.organization_id, v_project.id, 'project.read') THEN
    RETURN private.deny(v_project.organization_id, 'PROJECT.MEMBERS', 'NOT_FOUND', jsonb_build_object('project_id', p_project_id), p_request_id);
  END IF;
  IF NOT private.can_access_project(v_project.organization_id, v_project.id, 'project.members.manage') THEN
    RETURN private.deny(v_project.organization_id, 'PROJECT.MEMBERS', 'PROJECT_ACCESS_DENIED', jsonb_build_object('project_id', p_project_id), p_request_id);
  END IF;
  IF p_active AND NOT EXISTS (
    SELECT 1 FROM public.organization_memberships
    WHERE id = p_membership_id AND organization_id = v_project.organization_id AND status = 'active'
  ) THEN
    RETURN private.fail('MEMBERSHIP_NOT_ACTIVE');
  END IF;

  SELECT status INTO v_prev FROM public.project_members WHERE project_id = p_project_id AND membership_id = p_membership_id;
  IF v_prev IS NOT DISTINCT FROM v_status OR (v_prev IS NULL AND NOT p_active) THEN
    RETURN private.ok(jsonb_build_object('changed', false));
  END IF;

  BEGIN
    INSERT INTO public.project_members (organization_id, project_id, membership_id, status, assigned_by)
    VALUES (v_project.organization_id, p_project_id, p_membership_id, v_status, auth.uid())
    ON CONFLICT (project_id, membership_id) DO UPDATE SET status = EXCLUDED.status, assigned_by = EXCLUDED.assigned_by;
  EXCEPTION WHEN foreign_key_violation THEN RETURN private.fail('VALIDATION_FAILED');
  END;

  PERFORM private.audit(v_project.organization_id, v_project.id,
    CASE WHEN p_active THEN 'PROJECT.MEMBER_ADDED' ELSE 'PROJECT.MEMBER_REMOVED' END,
    'project_member', p_membership_id,
    jsonb_build_object('status', v_prev), jsonb_build_object('status', v_status), p_reason, p_request_id);
  RETURN private.ok(jsonb_build_object('changed', true));
END $$;

------------------------------------------------------------------------------------------
-- Invitations and membership lifecycle
------------------------------------------------------------------------------------------


-- 244 bits of CSPRNG entropy from two v4 UUIDs (built-in, no extension schema dependency).
CREATE OR REPLACE FUNCTION private.new_token() RETURNS text
LANGUAGE sql VOLATILE AS $$
  SELECT encode(uuid_send(gen_random_uuid()) || uuid_send(gen_random_uuid()), 'hex')
$$;

CREATE OR REPLACE FUNCTION private.token_hash(p_token text) RETURNS bytea
LANGUAGE sql IMMUTABLE AS $$ SELECT sha256(convert_to(p_token, 'UTF8')) $$;

-- Returns the raw token exactly once; only its SHA-256 is stored. Delivery is manual by an
-- administrator until a corporate delivery channel is approved.
CREATE OR REPLACE FUNCTION public.create_invitation(
  p_organization_id uuid, p_email text, p_role_code text, p_valid_hours integer DEFAULT 72, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_email text := lower(btrim(p_email));
  v_role public.roles;
  v_token text := private.new_token();
  v_inv public.invitations;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF NOT private.has_permission(p_organization_id, 'user.invite') THEN
    RETURN private.deny(p_organization_id, 'USER.INVITE', 'PERMISSION_DENIED', NULL, p_request_id);
  END IF;
  SELECT * INTO v_role FROM public.roles
  WHERE code = p_role_code AND status = 'active' AND (organization_id IS NULL OR organization_id = p_organization_id);
  IF NOT FOUND THEN RETURN private.fail('ROLE_NOT_FOUND'); END IF;
  IF v_role.is_privileged AND NOT private.has_permission(p_organization_id, 'role.assign_privileged') THEN
    RETURN private.deny(p_organization_id, 'USER.INVITE', 'PRIVILEGED_ROLE_DENIED', jsonb_build_object('role', p_role_code), p_request_id);
  END IF;
  IF p_valid_hours IS NULL OR p_valid_hours NOT BETWEEN 1 AND 168 THEN RETURN private.fail('VALIDATION_FAILED'); END IF;
  IF EXISTS (
    SELECT 1 FROM public.organization_memberships m JOIN public.profiles pr ON pr.id = m.user_id
    WHERE m.organization_id = p_organization_id AND pr.email = v_email AND m.status IN ('active', 'suspended')
  ) THEN
    RETURN private.fail('ALREADY_MEMBER');
  END IF;

  -- Expire stale pending invitations for this email before inserting a new one.
  UPDATE public.invitations SET status = 'expired'
  WHERE organization_id = p_organization_id AND email = v_email AND status = 'pending' AND expires_at <= now();

  BEGIN
    INSERT INTO public.invitations (organization_id, email, role_id, token_hash, expires_at, invited_by)
    VALUES (p_organization_id, v_email, v_role.id, private.token_hash(v_token),
            now() + make_interval(hours => p_valid_hours), auth.uid())
    RETURNING * INTO v_inv;
  EXCEPTION
    WHEN unique_violation THEN RETURN private.fail('INVITATION_PENDING');
    WHEN check_violation THEN RETURN private.fail('VALIDATION_FAILED');
  END;

  PERFORM private.audit(p_organization_id, NULL, 'USER.INVITED', 'invitation', v_inv.id, NULL,
    jsonb_build_object('role', v_role.code, 'expires_at', v_inv.expires_at), NULL, p_request_id);
  RETURN private.ok(jsonb_build_object('invitation_id', v_inv.id, 'token', v_token, 'expires_at', v_inv.expires_at));
END $$;

-- Accept with the caller's verified identity. Row lock makes concurrent reuse impossible.
CREATE OR REPLACE FUNCTION public.accept_invitation(p_token text, p_request_id uuid DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_user auth.users;
  v_inv public.invitations;
  v_membership public.organization_memberships;
BEGIN
  IF v_uid IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  SELECT * INTO v_user FROM auth.users WHERE id = v_uid;
  IF NOT FOUND OR v_user.email_confirmed_at IS NULL THEN
    RETURN private.deny(NULL, 'USER.ACCEPT_INVITATION', 'EMAIL_NOT_VERIFIED', NULL, p_request_id);
  END IF;

  SELECT * INTO v_inv FROM public.invitations
  WHERE token_hash = private.token_hash(coalesce(p_token, '')) FOR UPDATE;
  IF NOT FOUND OR v_inv.status <> 'pending' THEN
    RETURN private.deny(NULL, 'USER.ACCEPT_INVITATION', 'INVITATION_INVALID', NULL, p_request_id);
  END IF;
  IF v_inv.expires_at <= now() THEN
    UPDATE public.invitations SET status = 'expired' WHERE id = v_inv.id;
    RETURN private.deny(v_inv.organization_id, 'USER.ACCEPT_INVITATION', 'INVITATION_EXPIRED', NULL, p_request_id);
  END IF;
  IF lower(v_user.email) <> v_inv.email THEN
    RETURN private.deny(v_inv.organization_id, 'USER.ACCEPT_INVITATION', 'INVITATION_EMAIL_MISMATCH', NULL, p_request_id);
  END IF;

  INSERT INTO public.profiles (id, display_name, email)
  VALUES (v_uid, split_part(v_inv.email, '@', 1), v_inv.email)
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.organization_memberships (organization_id, user_id, status, invited_by, joined_at)
  VALUES (v_inv.organization_id, v_uid, 'active', v_inv.invited_by, now())
  ON CONFLICT (organization_id, user_id) DO UPDATE
    SET status = 'active', joined_at = coalesce(public.organization_memberships.joined_at, now()), suspended_at = NULL
    WHERE public.organization_memberships.status IN ('invited', 'revoked')
  RETURNING * INTO v_membership;
  IF v_membership.id IS NULL THEN RETURN private.fail('ALREADY_MEMBER'); END IF;

  INSERT INTO public.membership_roles (organization_id, membership_id, role_id, assigned_by)
  VALUES (v_inv.organization_id, v_membership.id, v_inv.role_id, v_inv.invited_by)
  ON CONFLICT DO NOTHING;

  UPDATE public.invitations SET status = 'accepted', accepted_by = v_uid, accepted_at = now() WHERE id = v_inv.id;

  PERFORM private.audit(v_inv.organization_id, NULL, 'USER.ACTIVATED', 'membership', v_membership.id,
    NULL, jsonb_build_object('status', 'active'), NULL, p_request_id);
  PERFORM private.audit(v_inv.organization_id, NULL, 'ROLE.ASSIGNED', 'membership', v_membership.id,
    NULL, jsonb_build_object('role_id', v_inv.role_id), 'invitation', p_request_id);
  RETURN private.ok(jsonb_build_object('organization_id', v_inv.organization_id, 'membership_id', v_membership.id));
END $$;

CREATE OR REPLACE FUNCTION public.revoke_invitation(p_invitation_id uuid, p_reason text DEFAULT NULL, p_request_id uuid DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_inv public.invitations;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  SELECT * INTO v_inv FROM public.invitations WHERE id = p_invitation_id FOR UPDATE;
  IF NOT FOUND OR NOT private.has_permission(v_inv.organization_id, 'user.invite') THEN
    RETURN private.deny(v_inv.organization_id, 'USER.REVOKE_INVITATION', 'NOT_FOUND', NULL, p_request_id);
  END IF;
  IF v_inv.status <> 'pending' THEN RETURN private.fail('INVITATION_NOT_PENDING'); END IF;
  UPDATE public.invitations SET status = 'revoked' WHERE id = v_inv.id;
  PERFORM private.audit(v_inv.organization_id, NULL, 'USER.REVOKED', 'invitation', v_inv.id,
    jsonb_build_object('status', 'pending'), jsonb_build_object('status', 'revoked'), p_reason, p_request_id);
  RETURN private.ok(jsonb_build_object('invitation_id', v_inv.id));
END $$;

-- Suspend / revoke / reactivate. Self-change and removing the last active admin are denied.
CREATE OR REPLACE FUNCTION public.set_membership_status(
  p_membership_id uuid, p_status text, p_reason text, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_m public.organization_memberships;
  v_is_admin boolean;
  v_target_privileged boolean;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF p_status NOT IN ('active', 'suspended', 'revoked') THEN RETURN private.fail('VALIDATION_FAILED'); END IF;
  IF p_reason IS NULL OR length(btrim(p_reason)) < 5 THEN RETURN private.fail('REASON_REQUIRED'); END IF;

  SELECT * INTO v_m FROM public.organization_memberships WHERE id = p_membership_id FOR UPDATE;
  IF NOT FOUND OR NOT private.has_permission(v_m.organization_id, 'user.suspend') THEN
    RETURN private.deny(v_m.organization_id, 'USER.STATUS', 'NOT_FOUND', NULL, p_request_id);
  END IF;
  IF v_m.user_id = auth.uid() THEN
    RETURN private.deny(v_m.organization_id, 'USER.STATUS', 'SELF_CHANGE_DENIED', NULL, p_request_id);
  END IF;
  SELECT EXISTS (SELECT 1 FROM public.membership_roles mr JOIN public.roles r ON r.id = mr.role_id
                 WHERE mr.membership_id = v_m.id AND r.is_privileged) INTO v_target_privileged;
  IF v_target_privileged AND NOT private.has_permission(v_m.organization_id, 'role.assign_privileged') THEN
    RETURN private.deny(v_m.organization_id, 'USER.STATUS', 'PRIVILEGED_TARGET_DENIED', NULL, p_request_id);
  END IF;
  IF v_m.status = p_status THEN RETURN private.ok(jsonb_build_object('changed', false)); END IF;
  IF v_m.status = 'revoked' AND p_status = 'suspended' THEN RETURN private.fail('INVALID_TRANSITION'); END IF;
  IF v_m.status = 'invited' THEN RETURN private.fail('INVALID_TRANSITION'); END IF;

  SELECT EXISTS (SELECT 1 FROM public.membership_roles mr JOIN public.roles r ON r.id = mr.role_id
                 WHERE mr.membership_id = v_m.id AND r.code = 'ORG_ADMIN' AND r.organization_id IS NULL) INTO v_is_admin;
  -- Serialize admin-count checks per organization.
  PERFORM 1 FROM public.organizations WHERE id = v_m.organization_id FOR UPDATE;
  IF v_is_admin AND v_m.status = 'active' AND p_status <> 'active' AND private.active_admin_count(v_m.organization_id) <= 1 THEN
    RETURN private.deny(v_m.organization_id, 'USER.STATUS', 'LAST_ADMIN', NULL, p_request_id);
  END IF;

  UPDATE public.organization_memberships SET
    status = p_status,
    suspended_at = CASE WHEN p_status = 'suspended' THEN now() WHEN p_status = 'active' THEN NULL ELSE suspended_at END
  WHERE id = v_m.id;

  PERFORM private.audit(v_m.organization_id, NULL,
    CASE p_status WHEN 'suspended' THEN 'USER.SUSPENDED' WHEN 'revoked' THEN 'USER.REVOKED' ELSE 'USER.REACTIVATED' END,
    'membership', v_m.id, jsonb_build_object('status', v_m.status), jsonb_build_object('status', p_status),
    btrim(p_reason), p_request_id);
  RETURN private.ok(jsonb_build_object('changed', true));
END $$;

-- Assign or revoke a role. No self-assignment; privileged roles need role.assign_privileged;
-- removing the last active ORG_ADMIN is denied.
CREATE OR REPLACE FUNCTION public.set_membership_role(
  p_membership_id uuid, p_role_code text, p_grant boolean, p_reason text, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_m public.organization_memberships;
  v_role public.roles;
  v_has boolean;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF p_reason IS NULL OR length(btrim(p_reason)) < 5 THEN RETURN private.fail('REASON_REQUIRED'); END IF;
  SELECT * INTO v_m FROM public.organization_memberships WHERE id = p_membership_id FOR UPDATE;
  IF NOT FOUND OR NOT private.has_permission(v_m.organization_id, 'role.assign') THEN
    RETURN private.deny(v_m.organization_id, 'ROLE.ASSIGN', 'NOT_FOUND', NULL, p_request_id);
  END IF;
  IF v_m.user_id = auth.uid() THEN
    RETURN private.deny(v_m.organization_id, 'ROLE.ASSIGN', 'SELF_ASSIGNMENT_DENIED', jsonb_build_object('role', p_role_code), p_request_id);
  END IF;
  SELECT * INTO v_role FROM public.roles
  WHERE code = p_role_code AND status = 'active' AND (organization_id IS NULL OR organization_id = v_m.organization_id);
  IF NOT FOUND THEN RETURN private.fail('ROLE_NOT_FOUND'); END IF;
  IF v_role.is_privileged AND NOT private.has_permission(v_m.organization_id, 'role.assign_privileged') THEN
    RETURN private.deny(v_m.organization_id, 'ROLE.ASSIGN', 'PRIVILEGED_ROLE_DENIED', jsonb_build_object('role', p_role_code), p_request_id);
  END IF;
  IF p_grant AND v_m.status <> 'active' THEN RETURN private.fail('MEMBERSHIP_NOT_ACTIVE'); END IF;

  SELECT EXISTS (SELECT 1 FROM public.membership_roles WHERE membership_id = v_m.id AND role_id = v_role.id) INTO v_has;
  IF v_has = p_grant THEN RETURN private.ok(jsonb_build_object('changed', false)); END IF;

  PERFORM 1 FROM public.organizations WHERE id = v_m.organization_id FOR UPDATE;
  IF NOT p_grant AND v_role.code = 'ORG_ADMIN' AND v_role.organization_id IS NULL
     AND v_m.status = 'active' AND private.active_admin_count(v_m.organization_id) <= 1 THEN
    RETURN private.deny(v_m.organization_id, 'ROLE.REVOKE', 'LAST_ADMIN', NULL, p_request_id);
  END IF;

  IF p_grant THEN
    INSERT INTO public.membership_roles (organization_id, membership_id, role_id, assigned_by)
    VALUES (v_m.organization_id, v_m.id, v_role.id, auth.uid());
  ELSE
    DELETE FROM public.membership_roles WHERE membership_id = v_m.id AND role_id = v_role.id;
  END IF;

  PERFORM private.audit(v_m.organization_id, NULL, CASE WHEN p_grant THEN 'ROLE.ASSIGNED' ELSE 'ROLE.REVOKED' END,
    'membership', v_m.id, NULL, jsonb_build_object('role', v_role.code), btrim(p_reason), p_request_id);
  RETURN private.ok(jsonb_build_object('changed', true));
END $$;

------------------------------------------------------------------------------------------
-- Execute grants: RPCs only for authenticated; internals stay private.
------------------------------------------------------------------------------------------
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA private FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.has_permission(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.can_access_project(uuid, uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.is_active_member(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION
  public.create_project(uuid, text, text, text, text, text, uuid),
  public.update_project(uuid, integer, jsonb, text, uuid),
  public.change_project_status(uuid, integer, text, text, uuid),
  public.archive_project(uuid, integer, text, uuid),
  public.set_project_member(uuid, uuid, boolean, text, uuid),
  public.create_invitation(uuid, text, text, integer, uuid),
  public.accept_invitation(text, uuid),
  public.revoke_invitation(uuid, text, uuid),
  public.set_membership_status(uuid, text, text, uuid),
  public.set_membership_role(uuid, text, boolean, text, uuid)
TO authenticated;
