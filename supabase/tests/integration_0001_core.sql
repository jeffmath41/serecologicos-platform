-- Integration checks for migration 0001. Any failed assertion raises and aborts.
BEGIN;

DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.permissions) = 20, 'permission catalog size';
  ASSERT (SELECT count(*) FROM public.roles WHERE organization_id IS NULL) = 10, 'global roles';
  ASSERT NOT EXISTS (
    SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relkind = 'r' AND NOT c.relrowsecurity
  ), 'RLS must be enabled on every public table';
END $$;

-- Synthetic fixtures (test only).
INSERT INTO auth.users (id, email) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'a@test.invalid'),
  ('00000000-0000-0000-0000-0000000000b1', 'b@test.invalid');
INSERT INTO public.profiles (id, display_name, email) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'Usuario A', 'a@test.invalid'),
  ('00000000-0000-0000-0000-0000000000b1', 'Usuario B', 'b@test.invalid');
INSERT INTO public.organizations (id, name, slug, country_code, currency) VALUES
  ('10000000-0000-0000-0000-00000000000a', 'Org A', 'org-a', 'CO', 'COP'),
  ('10000000-0000-0000-0000-00000000000b', 'Org B', 'org-b', 'CO', 'COP');
INSERT INTO public.organization_memberships (id, organization_id, user_id, status, joined_at) VALUES
  ('20000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000a1', 'active', now());
INSERT INTO public.roles (id, organization_id, code, name) VALUES
  ('30000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-00000000000b', 'ORG_B_CUSTOM', 'Rol de Org B');

-- Composite FK: membership of Org A cannot be attached under Org B.
DO $$ BEGIN
  BEGIN
    INSERT INTO public.membership_roles (organization_id, membership_id, role_id)
    SELECT '10000000-0000-0000-0000-00000000000b', '20000000-0000-0000-0000-00000000000a', id
    FROM public.roles WHERE code = 'VIEWER' AND organization_id IS NULL;
    RAISE EXCEPTION 'cross-org membership_roles accepted';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;
END $$;

-- Scope trigger: Org B role cannot be assigned to an Org A membership.
DO $$ BEGIN
  BEGIN
    INSERT INTO public.membership_roles (organization_id, membership_id, role_id)
    VALUES ('10000000-0000-0000-0000-00000000000a', '20000000-0000-0000-0000-00000000000a', '30000000-0000-0000-0000-00000000000b');
    RAISE EXCEPTION 'cross-org role accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END $$;

-- Active membership requires joined_at.
DO $$ BEGIN
  BEGIN
    INSERT INTO public.organization_memberships (organization_id, user_id, status)
    VALUES ('10000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000b1', 'active');
    RAISE EXCEPTION 'active membership without joined_at accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END $$;

ROLLBACK;
