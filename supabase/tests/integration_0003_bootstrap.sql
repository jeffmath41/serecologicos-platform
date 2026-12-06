-- Bootstrap: idempotent, null unknowns, phases unvalidated, single admin invitation, disabled after admin.
BEGIN;
\o /dev/null
CREATE TEMP TABLE r AS SELECT private.bootstrap_organization('Admin@Test.invalid') AS j;
CREATE TEMP TABLE r2 AS SELECT private.bootstrap_organization('admin@test.invalid') AS j;
\o
DO $$
DECLARE v_org uuid; v_token text;
BEGIN
  ASSERT (SELECT j->>'bootstrap' FROM r) = 'invitation_created', 'first run issues invitation';
  ASSERT (SELECT j->>'bootstrap' FROM r2) = 'invitation_pending', 'second run idempotent';
  SELECT (j->>'organization_id')::uuid, j->>'token' INTO v_org, v_token FROM r;
  ASSERT (SELECT count(*) FROM public.organizations WHERE slug = 'serecologicos') = 1, 'one org';
  ASSERT (SELECT tax_id IS NULL AND legal_name IS NULL FROM public.organizations WHERE id = v_org), 'unknowns null';
  ASSERT (SELECT lifecycle_status = 'draft' AND planned_start_date IS NULL AND manager_user_id IS NULL
          FROM public.projects WHERE code = 'UBT-EL-TUNAL'), 'UBT draft with null dates/manager';
  ASSERT (SELECT count(*) FROM public.project_phases WHERE status = 'proposed_unvalidated') = 5, 'phases unvalidated';
  ASSERT (SELECT count(*) FROM public.invitations) = 1, 'single invitation';
  ASSERT (SELECT count(*) FROM public.audit_events WHERE actor_type = 'system') = 2, 'bootstrap audited';

  -- Accept as the designated admin (synthetic identity).
  INSERT INTO auth.users (id, email, email_confirmed_at) VALUES ('d0000000-0000-0000-0000-000000000001', 'admin@test.invalid', now());
  PERFORM set_config('request.jwt.claim.sub', 'd0000000-0000-0000-0000-000000000001', true);
  ASSERT (public.accept_invitation(v_token)->>'ok')::boolean, 'admin accepts';
  ASSERT private.active_admin_count(v_org) = 1, 'admin active';
  ASSERT public.check_permission(v_org, 'role.assign_privileged'), 'check_permission true for admin';
  ASSERT NOT public.check_permission(v_org, 'audit.export'), 'admin cannot export (SPEC §9)';
  PERFORM set_config('request.jwt.claim.sub', '', true);
  ASSERT NOT public.check_permission(v_org, 'project.read'), 'no session => false';

  ASSERT private.bootstrap_organization('other@test.invalid')->>'bootstrap' = 'disabled_admin_exists', 'bootstrap disabled after admin';
  ASSERT (SELECT count(*) FROM public.invitations) = 1, 'no new invitation after admin exists';
END $$;

SET LOCAL ROLE authenticated;
DO $$ BEGIN
  BEGIN PERFORM private.bootstrap_organization('x@test.invalid'); RAISE EXCEPTION 'bootstrap callable by authenticated';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
ROLLBACK;
