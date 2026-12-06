-- Phase 01: feature flags (SPEC §14) and audited organization settings (ORGANIZATION.UPDATED).
-- Flags never replace permissions: server checks keep using RBAC/RLS.

------------------------------------------------------------------------------------------
-- Feature flags
------------------------------------------------------------------------------------------

CREATE TABLE public.feature_flags (
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE RESTRICT,
  key             text NOT NULL CHECK (key IN (
    'project_management_basic', 'user_management', 'audit_engine',
    'google_drive_ingestion', 'knowledge_rag', 'agent_orchestrator', 'financial_engine',
    'advanced_scheduling', 'reporting_engine', 'digital_twin', 'industrial_control')),
  enabled         boolean NOT NULL DEFAULT false,
  updated_at      timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (organization_id, key),
  -- Future modules are not implemented in Phase 01 and cannot be switched on.
  CONSTRAINT feature_flags_future_disabled CHECK (
    NOT enabled OR key IN ('project_management_basic', 'user_management', 'audit_engine'))
);

ALTER TABLE public.feature_flags ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.feature_flags FROM anon, authenticated;
GRANT SELECT ON public.feature_flags TO authenticated;
CREATE POLICY feature_flags_select ON public.feature_flags FOR SELECT TO authenticated
  USING (private.is_active_member(organization_id));

CREATE TRIGGER feature_flags_touch BEFORE UPDATE ON public.feature_flags
  FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER feature_flags_tenant_immutable BEFORE UPDATE ON public.feature_flags
  FOR EACH ROW EXECUTE FUNCTION private.reject_tenant_change();

CREATE OR REPLACE FUNCTION private.seed_feature_flags() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  -- During a data restore the dump already contains the flags; skipping only leaves flags
  -- missing, which is deny-by-default, so the switch cannot widen access.
  IF current_setting('sereco.restoring', true) = 'on' THEN RETURN NEW; END IF;
  INSERT INTO public.feature_flags (organization_id, key, enabled)
  SELECT NEW.id, k, k IN ('project_management_basic', 'user_management', 'audit_engine')
  FROM unnest(ARRAY['project_management_basic', 'user_management', 'audit_engine',
    'google_drive_ingestion', 'knowledge_rag', 'agent_orchestrator', 'financial_engine',
    'advanced_scheduling', 'reporting_engine', 'digital_twin', 'industrial_control']) AS k
  ON CONFLICT DO NOTHING;
  RETURN NEW;
END $$;

CREATE TRIGGER organizations_seed_flags AFTER INSERT ON public.organizations
  FOR EACH ROW EXECUTE FUNCTION private.seed_feature_flags();

INSERT INTO public.feature_flags (organization_id, key, enabled)
SELECT o.id, k, k IN ('project_management_basic', 'user_management', 'audit_engine')
FROM public.organizations o
CROSS JOIN unnest(ARRAY['project_management_basic', 'user_management', 'audit_engine',
  'google_drive_ingestion', 'knowledge_rag', 'agent_orchestrator', 'financial_engine',
  'advanced_scheduling', 'reporting_engine', 'digital_twin', 'industrial_control']) AS k
ON CONFLICT DO NOTHING;

CREATE OR REPLACE FUNCTION public.set_feature_flag(
  p_organization_id uuid, p_key text, p_enabled boolean, p_reason text, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_old public.feature_flags;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF NOT private.has_permission(p_organization_id, 'settings.update') THEN
    RETURN private.deny(p_organization_id, 'SETTINGS.UPDATE', 'PERMISSION_DENIED',
      jsonb_build_object('key', p_key), p_request_id);
  END IF;
  IF p_reason IS NULL OR length(btrim(p_reason)) < 5 OR p_enabled IS NULL THEN
    RETURN private.fail('VALIDATION_FAILED');
  END IF;
  SELECT * INTO v_old FROM public.feature_flags
   WHERE organization_id = p_organization_id AND key = p_key FOR UPDATE;
  IF NOT FOUND THEN RETURN private.fail('NOT_FOUND'); END IF;
  IF v_old.enabled = p_enabled THEN RETURN private.ok(jsonb_build_object('key', p_key, 'enabled', p_enabled)); END IF;
  BEGIN
    UPDATE public.feature_flags SET enabled = p_enabled
     WHERE organization_id = p_organization_id AND key = p_key;
  EXCEPTION WHEN check_violation THEN
    RETURN private.fail('MODULE_NOT_AVAILABLE');
  END;
  PERFORM private.audit(p_organization_id, NULL, 'SETTINGS.UPDATED', 'feature_flag', NULL,
    jsonb_build_object('key', p_key, 'enabled', v_old.enabled),
    jsonb_build_object('key', p_key, 'enabled', p_enabled), btrim(p_reason), p_request_id);
  RETURN private.ok(jsonb_build_object('key', p_key, 'enabled', p_enabled));
END $$;

------------------------------------------------------------------------------------------
-- Organization settings (optimistic concurrency + audit in the same transaction)
------------------------------------------------------------------------------------------

ALTER TABLE public.organizations ADD COLUMN version integer NOT NULL DEFAULT 1 CHECK (version > 0);

CREATE OR REPLACE FUNCTION public.update_organization(
  p_organization_id uuid, p_expected_version integer, p_changes jsonb, p_reason text, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_allowed constant text[] := ARRAY['name', 'legal_name', 'tax_id', 'timezone'];
  v_key text;
  v_old public.organizations;
  v_new public.organizations;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF NOT private.has_permission(p_organization_id, 'organization.update') THEN
    RETURN private.deny(p_organization_id, 'ORGANIZATION.UPDATE', 'PERMISSION_DENIED', '{}'::jsonb, p_request_id);
  END IF;
  IF p_changes IS NULL OR jsonb_typeof(p_changes) <> 'object' OR p_changes = '{}'::jsonb
     OR p_reason IS NULL OR length(btrim(p_reason)) < 5 THEN
    RETURN private.fail('VALIDATION_FAILED');
  END IF;
  FOR v_key IN SELECT jsonb_object_keys(p_changes) LOOP
    IF NOT v_key = ANY (v_allowed) THEN RETURN private.fail('FIELD_NOT_ALLOWED'); END IF;
  END LOOP;
  IF p_changes ? 'timezone' AND NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_timezone_names WHERE name = p_changes->>'timezone') THEN
    RETURN private.fail('VALIDATION_FAILED');
  END IF;

  SELECT * INTO v_old FROM public.organizations WHERE id = p_organization_id FOR UPDATE;
  IF NOT FOUND THEN RETURN private.fail('NOT_FOUND'); END IF;
  IF v_old.version <> p_expected_version THEN RETURN private.fail('VERSION_CONFLICT'); END IF;

  BEGIN
    UPDATE public.organizations o SET
      name       = CASE WHEN p_changes ? 'name' THEN btrim(p_changes->>'name') ELSE o.name END,
      legal_name = CASE WHEN p_changes ? 'legal_name' THEN NULLIF(btrim(p_changes->>'legal_name'), '') ELSE o.legal_name END,
      tax_id     = CASE WHEN p_changes ? 'tax_id' THEN NULLIF(btrim(p_changes->>'tax_id'), '') ELSE o.tax_id END,
      timezone   = CASE WHEN p_changes ? 'timezone' THEN p_changes->>'timezone' ELSE o.timezone END,
      version    = o.version + 1
    WHERE o.id = p_organization_id
    RETURNING * INTO v_new;
  EXCEPTION WHEN check_violation OR not_null_violation THEN
    RETURN private.fail('VALIDATION_FAILED');
  END;

  PERFORM private.audit(p_organization_id, NULL, 'ORGANIZATION.UPDATED', 'organization', p_organization_id,
    jsonb_build_object('name', v_old.name, 'legal_name', v_old.legal_name, 'tax_id', v_old.tax_id, 'timezone', v_old.timezone),
    jsonb_build_object('name', v_new.name, 'legal_name', v_new.legal_name, 'tax_id', v_new.tax_id, 'timezone', v_new.timezone),
    btrim(p_reason), p_request_id);
  RETURN private.ok(jsonb_build_object('id', v_new.id, 'version', v_new.version));
END $$;

REVOKE ALL ON FUNCTION public.set_feature_flag(uuid, text, boolean, text, uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.update_organization(uuid, integer, jsonb, text, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_feature_flag(uuid, text, boolean, text, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_organization(uuid, integer, jsonb, text, uuid) TO authenticated;
REVOKE ALL ON FUNCTION private.seed_feature_flags() FROM PUBLIC, anon, authenticated;
