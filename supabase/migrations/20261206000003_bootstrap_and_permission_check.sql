-- SERECOLOGICOS Platform · Migration 0003 · Permission check RPC for the server layer and
-- one-time corporate bootstrap (SPEC §7.3, §8).

-- System-issued invitations (bootstrap only) have no human inviter.
ALTER TABLE public.invitations ADD COLUMN issued_by_system boolean NOT NULL DEFAULT false;
ALTER TABLE public.invitations ALTER COLUMN invited_by DROP NOT NULL;
ALTER TABLE public.invitations ADD CONSTRAINT invitations_inviter_present
  CHECK (invited_by IS NOT NULL OR issued_by_system);
GRANT SELECT (issued_by_system) ON public.invitations TO authenticated;

-- Lets the server ask "may the CURRENT caller do X?". It never accepts a user id.
CREATE OR REPLACE FUNCTION public.check_permission(p_organization_id uuid, p_permission text, p_project_id uuid DEFAULT NULL)
RETURNS boolean
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
  SELECT CASE
    WHEN auth.uid() IS NULL THEN false
    WHEN p_project_id IS NULL THEN private.has_permission(p_organization_id, p_permission)
    ELSE private.can_access_project(p_organization_id, p_project_id, p_permission)
  END
$$;
REVOKE ALL ON FUNCTION public.check_permission(uuid, text, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.check_permission(uuid, text, uuid) TO authenticated;

-- One-time bootstrap, executed server-side by the database owner (never exposed to API roles).
-- Creates the organization, the UBT project record in 'draft' (registry initialization, not
-- real progress), the proposed phases as unvalidated, and a single ORG_ADMIN invitation.
-- Unknown facts (NIT, legal name, dates, manager, budget) stay NULL. Idempotent: re-running
-- returns the existing state; once an ORG_ADMIN is active it refuses to issue invitations.
CREATE OR REPLACE FUNCTION private.bootstrap_organization(p_admin_email text, p_valid_hours integer DEFAULT 72)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_email text := lower(btrim(p_admin_email));
  v_org public.organizations;
  v_project public.projects;
  v_role uuid;
  v_token text;
  v_inv public.invitations;
BEGIN
  IF v_email IS NULL OR position('@' in v_email) <= 1 THEN
    RAISE EXCEPTION 'valid admin email required' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.organizations (name, slug, country_code, timezone, currency, status)
  VALUES ('SERECOLÓGICOS', 'serecologicos', 'CO', 'America/Bogota', 'COP', 'active')
  ON CONFLICT (slug) DO NOTHING;
  SELECT * INTO v_org FROM public.organizations WHERE slug = 'serecologicos' FOR UPDATE;
  INSERT INTO public.organization_settings (organization_id) VALUES (v_org.id) ON CONFLICT DO NOTHING;

  INSERT INTO public.projects (organization_id, code, name, location, project_type, lifecycle_status)
  VALUES (v_org.id, 'UBT-EL-TUNAL', 'Unidad de Biotransformación El Tunal', 'El Tunal', 'industrial_biotransformation', 'draft')
  ON CONFLICT (organization_id, code) DO NOTHING
  RETURNING * INTO v_project;
  IF v_project.id IS NOT NULL THEN
    INSERT INTO public.project_phases (organization_id, project_id, code, name, sequence)
    VALUES (v_org.id, v_project.id, 'formulation', 'Formulación', 1),
           (v_org.id, v_project.id, 'engineering', 'Ingeniería', 2),
           (v_org.id, v_project.id, 'construction', 'Construcción', 3),
           (v_org.id, v_project.id, 'commissioning', 'Puesta en marcha', 4),
           (v_org.id, v_project.id, 'operation', 'Operación', 5);
    INSERT INTO public.audit_events (organization_id, project_id, actor_type, action, resource_type, resource_id, after_data, reason, source)
    VALUES (v_org.id, v_project.id, 'system', 'PROJECT.CREATED', 'project', v_project.id,
            private.project_snapshot(v_project), 'bootstrap corporativo', 'bootstrap');
  END IF;

  IF private.active_admin_count(v_org.id) > 0 THEN
    RETURN jsonb_build_object('organization_id', v_org.id, 'bootstrap', 'disabled_admin_exists');
  END IF;
  IF EXISTS (SELECT 1 FROM public.invitations WHERE organization_id = v_org.id AND status = 'pending' AND expires_at > now()) THEN
    RETURN jsonb_build_object('organization_id', v_org.id, 'bootstrap', 'invitation_pending');
  END IF;

  SELECT id INTO v_role FROM public.roles WHERE code = 'ORG_ADMIN' AND organization_id IS NULL;
  v_token := private.new_token();
  INSERT INTO public.invitations (organization_id, email, role_id, token_hash, expires_at, invited_by, issued_by_system)
  VALUES (v_org.id, v_email, v_role, private.token_hash(v_token), now() + make_interval(hours => p_valid_hours), NULL, true)
  RETURNING * INTO v_inv;
  INSERT INTO public.audit_events (organization_id, actor_type, action, resource_type, resource_id, after_data, reason, source)
  VALUES (v_org.id, 'system', 'USER.INVITED', 'invitation', v_inv.id,
          jsonb_build_object('role', 'ORG_ADMIN', 'expires_at', v_inv.expires_at), 'bootstrap corporativo', 'bootstrap');

  RETURN jsonb_build_object('organization_id', v_org.id, 'bootstrap', 'invitation_created',
                            'invitation_id', v_inv.id, 'token', v_token, 'expires_at', v_inv.expires_at);
END $$;
REVOKE ALL ON FUNCTION private.bootstrap_organization(text, integer) FROM PUBLIC, anon, authenticated;
