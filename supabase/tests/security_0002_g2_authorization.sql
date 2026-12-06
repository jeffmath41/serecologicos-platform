-- G2 authorization, isolation and audit tests (SPEC §18). Synthetic identities only.
-- Each DO block runs as the role/identity set just before it. Any failure aborts the run.
BEGIN;
\o /dev/null

CREATE SCHEMA tests;
CREATE FUNCTION tests.ok(r jsonb, label text) RETURNS jsonb LANGUAGE plpgsql AS $$
BEGIN
  IF NOT coalesce((r->>'ok')::boolean, false) THEN RAISE EXCEPTION '% expected ok, got %', label, r; END IF;
  RETURN r->'data';
END $$;
CREATE FUNCTION tests.err(r jsonb, code text, label text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF coalesce((r->>'ok')::boolean, true) OR r->'error'->>'code' IS DISTINCT FROM code THEN
    RAISE EXCEPTION '% expected error %, got %', label, code, r;
  END IF;
END $$;
CREATE FUNCTION tests.login(uid uuid) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', uid::text, true) $$;
CREATE TABLE tests.vars (k text PRIMARY KEY, v text);
GRANT USAGE ON SCHEMA tests TO authenticated, anon;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA tests TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE ON tests.vars TO authenticated;

-- ------------------------------------------------------------------ fixtures (as owner)
-- Users: a..01 admin A, a..02 architect, a..03 PM, a..04 engineer, a..05 auditor,
-- a..06 suspended engineer, a..07 executive, b..01 admin B, c..01 outsider,
-- c..02 invitee, c..03 unverified invitee.
INSERT INTO auth.users (id, email, email_confirmed_at) VALUES
  ('a0000000-0000-0000-0000-000000000001', 'admin.a@test.invalid', now()),
  ('a0000000-0000-0000-0000-000000000002', 'architect@test.invalid', now()),
  ('a0000000-0000-0000-0000-000000000003', 'pm.a@test.invalid', now()),
  ('a0000000-0000-0000-0000-000000000004', 'eng.a@test.invalid', now()),
  ('a0000000-0000-0000-0000-000000000005', 'auditor.a@test.invalid', now()),
  ('a0000000-0000-0000-0000-000000000006', 'susp.a@test.invalid', now()),
  ('a0000000-0000-0000-0000-000000000007', 'exec.a@test.invalid', now()),
  ('b0000000-0000-0000-0000-000000000001', 'admin.b@test.invalid', now()),
  ('c0000000-0000-0000-0000-000000000001', 'outsider@test.invalid', now()),
  ('c0000000-0000-0000-0000-000000000002', 'invitee@test.invalid', now()),
  ('c0000000-0000-0000-0000-000000000003', 'unverified@test.invalid', NULL);
INSERT INTO public.profiles (id, display_name, email)
SELECT id, split_part(email, '@', 1), email FROM auth.users
WHERE id::text LIKE 'a%' OR id::text LIKE 'b%';

INSERT INTO public.organizations (id, name, slug, country_code, currency) VALUES
  ('0a000000-0000-0000-0000-000000000000', 'Org A', 'org-a', 'CO', 'COP'),
  ('0b000000-0000-0000-0000-000000000000', 'Org B', 'org-b', 'CO', 'COP');

INSERT INTO public.organization_memberships (id, organization_id, user_id, status, joined_at) VALUES
  ('aa000000-0000-0000-0000-000000000001', '0a000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000001', 'active', now()),
  ('aa000000-0000-0000-0000-000000000002', '0a000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000002', 'active', now()),
  ('aa000000-0000-0000-0000-000000000003', '0a000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000003', 'active', now()),
  ('aa000000-0000-0000-0000-000000000004', '0a000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000004', 'active', now()),
  ('aa000000-0000-0000-0000-000000000005', '0a000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000005', 'active', now()),
  ('aa000000-0000-0000-0000-000000000006', '0a000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000006', 'active', now()),
  ('aa000000-0000-0000-0000-000000000007', '0a000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000007', 'active', now()),
  ('bb000000-0000-0000-0000-000000000001', '0b000000-0000-0000-0000-000000000000', 'b0000000-0000-0000-0000-000000000001', 'active', now());

INSERT INTO public.membership_roles (organization_id, membership_id, role_id)
SELECT m.organization_id, m.id, r.id
FROM (VALUES
  ('aa000000-0000-0000-0000-000000000001'::uuid, 'ORG_ADMIN'),
  ('aa000000-0000-0000-0000-000000000002'::uuid, 'CHIEF_ARCHITECT'),
  ('aa000000-0000-0000-0000-000000000003'::uuid, 'PROJECT_MANAGER'),
  ('aa000000-0000-0000-0000-000000000004'::uuid, 'ENGINEER'),
  ('aa000000-0000-0000-0000-000000000005'::uuid, 'AUDITOR'),
  ('aa000000-0000-0000-0000-000000000006'::uuid, 'ENGINEER'),
  ('aa000000-0000-0000-0000-000000000007'::uuid, 'EXECUTIVE'),
  ('bb000000-0000-0000-0000-000000000001'::uuid, 'ORG_ADMIN')
) AS x(mid, code)
JOIN public.organization_memberships m ON m.id = x.mid
JOIN public.roles r ON r.code = x.code AND r.organization_id IS NULL;

INSERT INTO public.projects (id, organization_id, code, name, project_type) VALUES
  ('9a000000-0000-0000-0000-000000000001', '0a000000-0000-0000-0000-000000000000', 'UBT-EL-TUNAL', 'Unidad de Biotransformación El Tunal', 'industrial_biotransformation'),
  ('9a000000-0000-0000-0000-000000000002', '0a000000-0000-0000-0000-000000000000', 'P2', 'Proyecto 2', 'industrial_biotransformation'),
  ('9b000000-0000-0000-0000-000000000001', '0b000000-0000-0000-0000-000000000000', 'PB', 'Proyecto B', 'industrial_biotransformation');

-- PM, engineer, auditor and suspended engineer are assigned to P1 only.
INSERT INTO public.project_members (organization_id, project_id, membership_id)
SELECT '0a000000-0000-0000-0000-000000000000', '9a000000-0000-0000-0000-000000000001', id
FROM public.organization_memberships
WHERE id IN ('aa000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000004',
             'aa000000-0000-0000-0000-000000000005', 'aa000000-0000-0000-0000-000000000006');

-- Composite FK (T15): a project member row cannot mix organizations.
DO $$ BEGIN
  BEGIN
    INSERT INTO public.project_members (organization_id, project_id, membership_id)
    VALUES ('0b000000-0000-0000-0000-000000000000', '9a000000-0000-0000-0000-000000000001', 'bb000000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'T15 cross-org project member accepted';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;
END $$;

-- Suspend a..06 after it already "had" a session (T03/T47 analogue).
UPDATE public.organization_memberships SET status = 'suspended', suspended_at = now()
WHERE id = 'aa000000-0000-0000-0000-000000000006';

SET LOCAL ROLE authenticated;

-- ------------------------------------------------------------------ T06/T07/T12/T33 PM edits P1
SELECT tests.login('a0000000-0000-0000-0000-000000000003');
DO $$
DECLARE d jsonb;
BEGIN
  ASSERT (SELECT count(*) FROM public.projects) = 1, 'T10 PM must only see assigned project';
  d := tests.ok(public.update_project('9a000000-0000-0000-0000-000000000001', 1,
         '{"location":"El Tunal","planned_start_date":"2027-01-10","planned_end_date":"2027-12-20"}', 'ajuste'), 'T07 update');
  ASSERT (d->>'version')::int = 2, 'T07 version bump';
  PERFORM tests.err(public.update_project('9a000000-0000-0000-0000-000000000001', 1, '{"name":"x"}'), 'VERSION_CONFLICT', 'T33 stale version');
  PERFORM tests.err(public.update_project('9a000000-0000-0000-0000-000000000001', 2, '{"organization_id":"0b000000-0000-0000-0000-000000000000"}'), 'FIELD_NOT_ALLOWED', 'T15 mass assignment');
  PERFORM tests.err(public.update_project('9a000000-0000-0000-0000-000000000001', 2, '{"planned_end_date":"2026-01-01"}'), 'VALIDATION_FAILED', 'dates end>=start');
  PERFORM tests.err(public.change_project_status('9a000000-0000-0000-0000-000000000001', 2, 'operational', 'salto arbitrario'), 'INVALID_TRANSITION', 'transition jump');
  PERFORM tests.err(public.change_project_status('9a000000-0000-0000-0000-000000000001', 2, 'planning', NULL), 'REASON_REQUIRED', 'reason required');
  PERFORM tests.ok(public.change_project_status('9a000000-0000-0000-0000-000000000001', 2, 'planning', 'Inicio de planificación'), 'status change');
  ASSERT (SELECT actor_id FROM public.audit_events WHERE action = 'PROJECT.STATUS_CHANGED') = 'a0000000-0000-0000-0000-000000000003', 'T12 actor from session';
  ASSERT (SELECT before_data->>'lifecycle_status' || '>' || (after_data->>'lifecycle_status') FROM public.audit_events WHERE action = 'PROJECT.STATUS_CHANGED') = 'draft>planning', 'status audit diff';
  ASSERT (SELECT count(*) FROM public.audit_events WHERE project_id = '9a000000-0000-0000-0000-000000000001') = 2, 'PM sees P1 audit';
  PERFORM tests.err(public.create_project('0a000000-0000-0000-0000-000000000000', 'NEW', 'Nuevo', 'industrial_biotransformation'), 'PROJECT_ACCESS_DENIED', 'PM cannot create');
  PERFORM tests.err(public.archive_project('9a000000-0000-0000-0000-000000000001', 3, 'archivar ahora'), 'PROJECT_ACCESS_DENIED', 'PM cannot archive');
END $$;

-- ------------------------------------------------------------------ T14/T16/T17 direct writes
SELECT tests.login('a0000000-0000-0000-0000-000000000003');
DO $$ BEGIN
  BEGIN UPDATE public.projects SET name = 'direct'; RAISE EXCEPTION 'T14 direct update allowed';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN INSERT INTO public.audit_events (organization_id, actor_type, action, resource_type) VALUES ('0a000000-0000-0000-0000-000000000000', 'user', 'PROJECT.CREATED', 'project');
    RAISE EXCEPTION 'T17 fabricated audit insert allowed';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN UPDATE public.audit_events SET reason = 'x'; RAISE EXCEPTION 'T16 audit update allowed';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN DELETE FROM public.audit_events; RAISE EXCEPTION 'T17 audit delete allowed';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN PERFORM private.audit('0a000000-0000-0000-0000-000000000000', NULL, 'PROJECT.CREATED', 'project', NULL, NULL, NULL, NULL, NULL);
    RAISE EXCEPTION 'T17 private.audit callable';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN PERFORM token_hash FROM public.invitations; RAISE EXCEPTION 'token_hash readable';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;

-- ------------------------------------------------------------------ T10 engineer
SELECT tests.login('a0000000-0000-0000-0000-000000000004');
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.projects) = 1, 'T10 engineer sees only P1';
  PERFORM tests.err(public.update_project('9a000000-0000-0000-0000-000000000001', 3, '{"name":"x"}'), 'PROJECT_ACCESS_DENIED', 'engineer read-only');
  PERFORM tests.err(public.update_project('9a000000-0000-0000-0000-000000000002', 1, '{"name":"x"}'), 'NOT_FOUND', 'T10 unassigned project');
  ASSERT (SELECT count(*) FROM public.audit_events) = 0, 'engineer has no audit.read';
END $$;

-- ------------------------------------------------------------------ T03/T47-like suspended user
SELECT tests.login('a0000000-0000-0000-0000-000000000006');
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.projects) = 0, 'T03 suspended sees projects';
  ASSERT (SELECT count(*) FROM public.organizations) = 0, 'T03 suspended sees org';
  PERFORM tests.err(public.update_project('9a000000-0000-0000-0000-000000000001', 3, '{"name":"x"}'), 'NOT_FOUND', 'T03 suspended update');
END $$;

-- ------------------------------------------------------------------ T09 cross-organization
SELECT tests.login('b0000000-0000-0000-0000-000000000001');
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.projects) = 1, 'T09 admin B sees only PB';
  ASSERT NOT EXISTS (SELECT 1 FROM public.profiles WHERE email LIKE '%.a@test.invalid'), 'T09 profile enumeration across orgs';
  ASSERT NOT EXISTS (SELECT 1 FROM public.audit_events WHERE organization_id = '0a000000-0000-0000-0000-000000000000'), 'T09 audit leak';
  PERFORM tests.err(public.update_project('9a000000-0000-0000-0000-000000000001', 3, '{"name":"x"}'), 'NOT_FOUND', 'T09 cross-org write');
  PERFORM tests.err(public.create_project('0a000000-0000-0000-0000-000000000000', 'X', 'X', 'industrial_biotransformation'), 'PROJECT_ACCESS_DENIED', 'T09 create in other org');
  PERFORM tests.err(public.set_membership_status('aa000000-0000-0000-0000-000000000004', 'suspended', 'intento cruzado'), 'NOT_FOUND', 'T09 cross-org suspend');
END $$;

-- ------------------------------------------------------------------ T42-T46 Chief Architect
SELECT tests.login('a0000000-0000-0000-0000-000000000002');
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.projects) = 2, 'T42 architect sees all org A projects without assignment';
  PERFORM tests.ok(public.update_project('9a000000-0000-0000-0000-000000000002', 1, '{"description":"Ajuste técnico"}'), 'T42 architect edits unassigned project');
  ASSERT (SELECT count(*) FROM public.projects WHERE organization_id = '0b000000-0000-0000-0000-000000000000') = 0, 'T43 architect sees org B';
  PERFORM tests.err(public.update_project('9b000000-0000-0000-0000-000000000001', 1, '{"name":"x"}'), 'NOT_FOUND', 'T43 architect writes org B');
  ASSERT (SELECT count(*) FROM public.audit_events) >= 3, 'T45 architect reads org audit';
  ASSERT private.has_permission('0a000000-0000-0000-0000-000000000000', 'audit.export'), 'T45 architect has audit.export';
  BEGIN UPDATE public.audit_events SET reason = 'x'; RAISE EXCEPTION 'T44 architect modified audit';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  PERFORM tests.err(public.set_membership_role('aa000000-0000-0000-0000-000000000002', 'ORG_ADMIN', true, 'autoescalada'), 'SELF_ASSIGNMENT_DENIED', 'T46 self-assign');
  PERFORM tests.err(public.set_membership_role('aa000000-0000-0000-0000-000000000004', 'ORG_ADMIN', true, 'escalar a otro'), 'PRIVILEGED_ROLE_DENIED', 'T11 architect grants privileged');
  PERFORM tests.err(public.create_invitation('0a000000-0000-0000-0000-000000000000', 'new.admin@test.invalid', 'ORG_ADMIN'), 'PRIVILEGED_ROLE_DENIED', 'T30 architect invites admin');
  PERFORM tests.err(public.set_membership_status('aa000000-0000-0000-0000-000000000001', 'suspended', 'suspender admin'), 'PRIVILEGED_TARGET_DENIED', 'architect suspends admin');
  ASSERT NOT EXISTS (SELECT 1 FROM public.permissions WHERE code LIKE 'finance.%' OR code LIKE '%approve%'), 'T46 no approval permissions exist';
END $$;

-- ------------------------------------------------------------------ T11 escalation by ordinary users
SELECT tests.login('a0000000-0000-0000-0000-000000000004');
DO $$ BEGIN
  PERFORM tests.err(public.set_membership_role('aa000000-0000-0000-0000-000000000004', 'ORG_ADMIN', true, 'autoescalada'), 'NOT_FOUND', 'T11 engineer self-escalation');
  PERFORM tests.err(public.create_invitation('0a000000-0000-0000-0000-000000000000', 'x@test.invalid', 'VIEWER'), 'PERMISSION_DENIED', 'T30 engineer invites');
END $$;

-- ------------------------------------------------------------------ Executive needs assignment (no implicit org-wide scope)
SELECT tests.login('a0000000-0000-0000-0000-000000000007');
DO $$
DECLARE d jsonb;
BEGIN
  ASSERT (SELECT count(*) FROM public.projects) = 0, 'executive without assignment sees no project';
  d := tests.ok(public.create_project('0a000000-0000-0000-0000-000000000000', 'NEW-1', 'Nuevo', 'industrial_biotransformation', NULL, NULL), 'T06 executive creates');
  ASSERT (SELECT count(*) FROM public.projects) = 0, 'creator still needs assignment to read';
END $$;

-- ------------------------------------------------------------------ Admin: archive, members, invitations, last admin
SELECT tests.login('a0000000-0000-0000-0000-000000000001');
DO $$
DECLARE d jsonb; v_token text; v_inv uuid;
BEGIN
  ASSERT (SELECT count(*) FROM public.audit_events WHERE action = 'PROJECT.CREATED') = 1, 'T06 create audited';
  PERFORM tests.ok(public.archive_project('9a000000-0000-0000-0000-000000000002', 2, 'Proyecto de prueba retirado'), 'T08 archive');
  ASSERT (SELECT lifecycle_status FROM public.projects WHERE id = '9a000000-0000-0000-0000-000000000002') = 'archived', 'T08 still readable';
  ASSERT (SELECT count(*) FROM public.audit_events WHERE project_id = '9a000000-0000-0000-0000-000000000002') = 2, 'T08 history kept';
  PERFORM tests.err(public.update_project('9a000000-0000-0000-0000-000000000002', 3, '{"name":"x"}'), 'PROJECT_ARCHIVED', 'archived immutable');

  PERFORM tests.ok(public.set_project_member('9a000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000007', true), 'member add');
  PERFORM tests.err(public.set_project_member('9a000000-0000-0000-0000-000000000001', 'bb000000-0000-0000-0000-000000000001', true), 'MEMBERSHIP_NOT_ACTIVE', 'T15 add other-org member');

  PERFORM tests.err(public.set_membership_role('aa000000-0000-0000-0000-000000000001', 'ORG_ADMIN', false, 'retirarme'), 'SELF_ASSIGNMENT_DENIED', 'T31 sole admin self-removal');
  PERFORM tests.err(public.set_membership_status('aa000000-0000-0000-0000-000000000001', 'revoked', 'retirarme'), 'SELF_CHANGE_DENIED', 'T31 self revoke');

  d := tests.ok(public.create_invitation('0a000000-0000-0000-0000-000000000000', ' Invitee@Test.invalid ', 'VIEWER', 72), 'invite');
  INSERT INTO tests.vars VALUES ('token', d->>'token'), ('inv', d->>'invitation_id');
  ASSERT length(d->>'token') = 64, 'token length';
  PERFORM tests.err(public.create_invitation('0a000000-0000-0000-0000-000000000000', 'invitee@test.invalid', 'VIEWER', 72), 'INVITATION_PENDING', 'duplicate pending invite');
  d := tests.ok(public.create_invitation('0a000000-0000-0000-0000-000000000000', 'unverified@test.invalid', 'VIEWER', 72), 'invite unverified');
  INSERT INTO tests.vars VALUES ('token_unverified', d->>'token');
  d := tests.ok(public.create_invitation('0a000000-0000-0000-0000-000000000000', 'outsider@test.invalid', 'VIEWER', 72), 'invite outsider');
  INSERT INTO tests.vars VALUES ('token_expired', d->>'token'), ('inv_expired', d->>'invitation_id');

  PERFORM tests.ok(public.set_membership_status('aa000000-0000-0000-0000-000000000002', 'suspended', 'Prueba T47'), 'suspend architect');
END $$;

-- ------------------------------------------------------------------ T47 suspended architect
SELECT tests.login('a0000000-0000-0000-0000-000000000002');
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.projects) = 0, 'T47 suspended architect still sees projects';
  ASSERT (SELECT count(*) FROM public.audit_events) = 0, 'T47 suspended architect still sees audit';
END $$;

-- ------------------------------------------------------------------ T02 / T04 / T05 invitations
RESET ROLE;
UPDATE public.invitations SET expires_at = now() - interval '1 minute'
WHERE id = (SELECT v::uuid FROM tests.vars WHERE k = 'inv_expired');
SET LOCAL ROLE authenticated;

SELECT tests.login('c0000000-0000-0000-0000-000000000001');
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.projects) = 0 AND (SELECT count(*) FROM public.organizations) = 0, 'T02 uninvited identity has no access';
  PERFORM tests.err(public.accept_invitation((SELECT v FROM tests.vars WHERE k = 'token')), 'INVITATION_EMAIL_MISMATCH', 'token stolen by other email');
  PERFORM tests.err(public.accept_invitation((SELECT v FROM tests.vars WHERE k = 'token_expired')), 'INVITATION_EXPIRED', 'T04 expired');
  PERFORM tests.err(public.accept_invitation('not-a-token'), 'INVITATION_INVALID', 'bad token');
END $$;

SELECT tests.login('c0000000-0000-0000-0000-000000000003');
DO $$ BEGIN
  PERFORM tests.err(public.accept_invitation((SELECT v FROM tests.vars WHERE k = 'token_unverified')), 'EMAIL_NOT_VERIFIED', 'unverified email');
END $$;

SELECT tests.login('c0000000-0000-0000-0000-000000000002');
DO $$ BEGIN
  PERFORM tests.ok(public.accept_invitation((SELECT v FROM tests.vars WHERE k = 'token')), 'T01-domain accept');
  ASSERT (SELECT count(*) FROM public.organizations) = 1, 'invitee now sees org';
  ASSERT (SELECT count(*) FROM public.projects) = 0, 'invitee needs project assignment';
  PERFORM tests.err(public.accept_invitation((SELECT v FROM tests.vars WHERE k = 'token')), 'INVITATION_INVALID', 'T05 reuse');
END $$;

-- ------------------------------------------------------------------ T13 anonymous
RESET ROLE;
SET LOCAL ROLE anon;
SELECT set_config('request.jwt.claim.sub', '', true);
DO $$ BEGIN
  BEGIN PERFORM public.update_project('9a000000-0000-0000-0000-000000000001', 3, '{"name":"x"}');
    RAISE EXCEPTION 'T13 anon executed RPC';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN PERFORM 1 FROM public.projects; RAISE EXCEPTION 'T13 anon read projects';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;

-- ------------------------------------------------------------------ T39 denied attempts recorded; T16 owner-level append-only
RESET ROLE;
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.security_events WHERE result = 'denied') >= 15, 'T39 denied attempts recorded';
  ASSERT NOT EXISTS (SELECT 1 FROM public.security_events WHERE sanitized_details::text ~ '[0-9a-f]{64}'), 'no tokens in security events';
  BEGIN UPDATE public.audit_events SET reason = 'x'; RAISE EXCEPTION 'T16 owner update allowed';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;

-- ------------------------------------------------------------------ T18 audit failure rolls back the mutation
CREATE FUNCTION tests.fail_audit() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION 'simulated audit failure'; END $$;
CREATE TRIGGER zz_fail_audit BEFORE INSERT ON public.audit_events FOR EACH ROW EXECUTE FUNCTION tests.fail_audit();
SET LOCAL ROLE authenticated;
SELECT tests.login('a0000000-0000-0000-0000-000000000003');
DO $$
DECLARE v_before int;
BEGIN
  SELECT version INTO v_before FROM public.projects WHERE id = '9a000000-0000-0000-0000-000000000001';
  BEGIN
    PERFORM public.update_project('9a000000-0000-0000-0000-000000000001', v_before, '{"name":"Debe revertirse"}');
    RAISE EXCEPTION 'T18 mutation succeeded without audit';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'simulated audit failure' THEN RAISE; END IF;
  END;
  ASSERT (SELECT version FROM public.projects WHERE id = '9a000000-0000-0000-0000-000000000001') = v_before, 'T18 mutation persisted';
  ASSERT (SELECT name FROM public.projects WHERE id = '9a000000-0000-0000-0000-000000000001') <> 'Debe revertirse', 'T18 name persisted';
END $$;

ROLLBACK;
