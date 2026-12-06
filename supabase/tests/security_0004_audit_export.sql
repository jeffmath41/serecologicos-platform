-- T37/T45: only audit.export holders export; export is recorded; ORG_ADMIN cannot export (SPEC §9).
BEGIN;
\o /dev/null
INSERT INTO auth.users (id, email, email_confirmed_at) VALUES
  ('e0000000-0000-0000-0000-000000000001', 'admin@test.invalid', now()),
  ('e0000000-0000-0000-0000-000000000002', 'auditor@test.invalid', now());
INSERT INTO public.profiles (id, display_name, email) SELECT id, 'x', email FROM auth.users WHERE id::text LIKE 'e%';
INSERT INTO public.organizations (id, name, slug, country_code, currency) VALUES ('0e000000-0000-0000-0000-000000000000', 'Org', 'org-e', 'CO', 'COP');
INSERT INTO public.organization_memberships (id, organization_id, user_id, status, joined_at) VALUES
  ('ee000000-0000-0000-0000-000000000001', '0e000000-0000-0000-0000-000000000000', 'e0000000-0000-0000-0000-000000000001', 'active', now()),
  ('ee000000-0000-0000-0000-000000000002', '0e000000-0000-0000-0000-000000000000', 'e0000000-0000-0000-0000-000000000002', 'active', now());
INSERT INTO public.membership_roles (organization_id, membership_id, role_id)
SELECT '0e000000-0000-0000-0000-000000000000', x.mid, r.id FROM (VALUES
  ('ee000000-0000-0000-0000-000000000001'::uuid, 'ORG_ADMIN'),
  ('ee000000-0000-0000-0000-000000000002'::uuid, 'AUDITOR')) x(mid, code)
JOIN public.roles r ON r.code = x.code AND r.organization_id IS NULL;
-- Auditor needs org-wide scope for org-level export: grant explicitly via a custom approved role.
INSERT INTO public.roles (id, organization_id, code, name) VALUES ('ef000000-0000-0000-0000-000000000001', '0e000000-0000-0000-0000-000000000000', 'AUDIT_ORG_SCOPE', 'Alcance organizacional de auditoría');
INSERT INTO public.role_permissions SELECT 'ef000000-0000-0000-0000-000000000001', id FROM public.permissions WHERE code = 'organization.scope.all_projects';
INSERT INTO public.membership_roles VALUES ('0e000000-0000-0000-0000-000000000000', 'ee000000-0000-0000-0000-000000000002', 'ef000000-0000-0000-0000-000000000001', NULL, now());
INSERT INTO public.audit_events (organization_id, actor_type, action, resource_type, reason)
VALUES ('0e000000-0000-0000-0000-000000000000', 'system', 'SETTINGS.UPDATED', 'settings', '=HYPERLINK("http://x")');
\o
SET LOCAL ROLE authenticated;
DO $$
DECLARE r jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', 'e0000000-0000-0000-0000-000000000001', true);
  r := public.export_audit_events('0e000000-0000-0000-0000-000000000000', now() - interval '1 day', now() + interval '1 minute');
  ASSERT r->'error'->>'code' = 'PERMISSION_DENIED', 'ORG_ADMIN must not export';

  PERFORM set_config('request.jwt.claim.sub', 'e0000000-0000-0000-0000-000000000002', true);
  r := public.export_audit_events('0e000000-0000-0000-0000-000000000000', now() + interval '1 day', now());
  ASSERT r->'error'->>'code' = 'VALIDATION_FAILED', 'inverted range rejected';
  r := public.export_audit_events('0e000000-0000-0000-0000-000000000000', now() - interval '1 day', now() + interval '1 minute');
  ASSERT (r->>'ok')::boolean AND (r->'data'->>'count')::int = 1, 'auditor exports';
  ASSERT (SELECT count(*) FROM public.audit_events WHERE action = 'AUDIT.EXPORTED' AND actor_id = 'e0000000-0000-0000-0000-000000000002') = 1, 'export recorded';
  ASSERT (SELECT count(*) FROM public.security_events WHERE sanitized_details->>'attempted' = 'AUDIT.EXPORT') = 1, 'denied export recorded';
END $$;
ROLLBACK;
