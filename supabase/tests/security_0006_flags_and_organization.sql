-- T25: future modules stay disabled even via direct RPC; flags readable only by members.
-- ORGANIZATION.UPDATED: permission, optimistic concurrency and audit in one transaction.
BEGIN;
\o /dev/null
INSERT INTO auth.users (id, email, email_confirmed_at) VALUES
  ('f0000000-0000-0000-0000-000000000001', 'admin6@test.invalid', now()),
  ('f0000000-0000-0000-0000-000000000002', 'viewer6@test.invalid', now()),
  ('f0000000-0000-0000-0000-000000000003', 'outsider6@test.invalid', now());
INSERT INTO public.profiles (id, display_name, email) SELECT id, 'x', email FROM auth.users WHERE id::text LIKE 'f%';
INSERT INTO public.organizations (id, name, slug, country_code, currency) VALUES
  ('0f000000-0000-0000-0000-000000000001', 'Org F', 'org-f', 'CO', 'COP'),
  ('0f000000-0000-0000-0000-000000000002', 'Org G', 'org-g', 'CO', 'COP');
INSERT INTO public.organization_memberships (id, organization_id, user_id, status, joined_at) VALUES
  ('ff000000-0000-0000-0000-000000000001', '0f000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', 'active', now()),
  ('ff000000-0000-0000-0000-000000000002', '0f000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000002', 'active', now()),
  ('ff000000-0000-0000-0000-000000000003', '0f000000-0000-0000-0000-000000000002', 'f0000000-0000-0000-0000-000000000003', 'active', now());
INSERT INTO public.membership_roles (organization_id, membership_id, role_id)
SELECT x.org, x.mid, r.id FROM (VALUES
  ('0f000000-0000-0000-0000-000000000001'::uuid, 'ff000000-0000-0000-0000-000000000001'::uuid, 'ORG_ADMIN'),
  ('0f000000-0000-0000-0000-000000000001'::uuid, 'ff000000-0000-0000-0000-000000000002'::uuid, 'VIEWER'),
  ('0f000000-0000-0000-0000-000000000002'::uuid, 'ff000000-0000-0000-0000-000000000003'::uuid, 'ORG_ADMIN')) x(org, mid, code)
JOIN public.roles r ON r.code = x.code AND r.organization_id IS NULL;
\o
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.feature_flags WHERE organization_id = '0f000000-0000-0000-0000-000000000001') = 11, 'flags seeded';
  ASSERT (SELECT count(*) FROM public.feature_flags WHERE organization_id = '0f000000-0000-0000-0000-000000000001' AND enabled) = 3, 'only base modules enabled';
END $$;
SET LOCAL ROLE authenticated;
DO $$
DECLARE r jsonb; n int;
BEGIN
  -- Outsider (other org) sees no flags of Org F.
  PERFORM set_config('request.jwt.claim.sub', 'f0000000-0000-0000-0000-000000000003', true);
  SELECT count(*) INTO n FROM public.feature_flags WHERE organization_id = '0f000000-0000-0000-0000-000000000001';
  ASSERT n = 0, 'cross-org flags hidden';
  r := public.update_organization('0f000000-0000-0000-0000-000000000001', 1, '{"name":"X"}', 'cambio ajeno');
  ASSERT r->'error'->>'code' = 'PERMISSION_DENIED', 'cross-org update denied';

  -- Viewer: reads flags, cannot change them nor the organization.
  PERFORM set_config('request.jwt.claim.sub', 'f0000000-0000-0000-0000-000000000002', true);
  SELECT count(*) INTO n FROM public.feature_flags WHERE organization_id = '0f000000-0000-0000-0000-000000000001';
  ASSERT n = 11, 'member reads flags';
  r := public.set_feature_flag('0f000000-0000-0000-0000-000000000001', 'audit_engine', false, 'prueba viewer');
  ASSERT r->'error'->>'code' = 'PERMISSION_DENIED', 'viewer cannot toggle';
  r := public.update_organization('0f000000-0000-0000-0000-000000000001', 1, '{"name":"X"}', 'prueba viewer');
  ASSERT r->'error'->>'code' = 'PERMISSION_DENIED', 'viewer cannot update org';
  BEGIN
    UPDATE public.feature_flags SET enabled = true WHERE key = 'knowledge_rag';
    ASSERT false, 'direct update must fail';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Admin: future modules cannot be enabled, even through the RPC.
  PERFORM set_config('request.jwt.claim.sub', 'f0000000-0000-0000-0000-000000000001', true);
  r := public.set_feature_flag('0f000000-0000-0000-0000-000000000001', 'knowledge_rag', true, 'intento de habilitar');
  ASSERT r->'error'->>'code' = 'MODULE_NOT_AVAILABLE', 'future module stays off';
  r := public.set_feature_flag('0f000000-0000-0000-0000-000000000001', 'nonexistent', true, 'clave inexistente');
  ASSERT r->'error'->>'code' = 'NOT_FOUND', 'unknown flag';
  r := public.set_feature_flag('0f000000-0000-0000-0000-000000000001', 'audit_engine', false, 'pausa de prueba');
  ASSERT (r->>'ok')::boolean, 'base flag toggles';

  -- Organization update: validation, allow-list, concurrency, audit.
  r := public.update_organization('0f000000-0000-0000-0000-000000000001', 1, '{"slug":"x"}', 'campo no permitido');
  ASSERT r->'error'->>'code' = 'FIELD_NOT_ALLOWED', 'slug not editable';
  r := public.update_organization('0f000000-0000-0000-0000-000000000001', 1, '{"timezone":"Mars/Base"}', 'zona invalida');
  ASSERT r->'error'->>'code' = 'VALIDATION_FAILED', 'timezone validated';
  r := public.update_organization('0f000000-0000-0000-0000-000000000001', 1, '{"name":"Org F2"}', 'no');
  ASSERT r->'error'->>'code' = 'VALIDATION_FAILED', 'reason required';
  r := public.update_organization('0f000000-0000-0000-0000-000000000001', 1, '{"name":"Org F2","legal_name":"Org F SAS"}', 'razón social');
  ASSERT (r->>'ok')::boolean AND (r->'data'->>'version')::int = 2, 'org updated';
  r := public.update_organization('0f000000-0000-0000-0000-000000000001', 1, '{"name":"Org F3"}', 'version vieja');
  ASSERT r->'error'->>'code' = 'VERSION_CONFLICT', 'stale version rejected';
END $$;
RESET ROLE;
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.audit_events WHERE organization_id = '0f000000-0000-0000-0000-000000000001' AND action = 'ORGANIZATION.UPDATED'
          AND before_data->>'name' = 'Org F' AND after_data->>'name' = 'Org F2') = 1, 'org update audited';
  ASSERT (SELECT count(*) FROM public.audit_events WHERE organization_id = '0f000000-0000-0000-0000-000000000001' AND action = 'SETTINGS.UPDATED') = 1, 'flag change audited';
  ASSERT (SELECT enabled FROM public.feature_flags WHERE organization_id = '0f000000-0000-0000-0000-000000000001' AND key = 'knowledge_rag') = false, 'rag still off';
END $$;
ROLLBACK;
