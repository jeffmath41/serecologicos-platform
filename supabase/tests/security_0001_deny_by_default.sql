-- Before G2 policies exist, anon and authenticated must not read or write anything.
BEGIN;
INSERT INTO public.organizations (name, slug, country_code, currency) VALUES ('Org', 'org', 'CO', 'COP');

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000a1', true);
DO $$ BEGIN
  BEGIN
    PERFORM 1 FROM public.organizations;
    RAISE EXCEPTION 'authenticated could read organizations';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    INSERT INTO public.permissions (code, description) VALUES ('x.y', 'fabricated');
    RAISE EXCEPTION 'authenticated could insert permissions';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;
RESET ROLE;

SET LOCAL ROLE anon;
DO $$ BEGIN
  BEGIN
    PERFORM 1 FROM public.profiles;
    RAISE EXCEPTION 'anon could read profiles';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;
ROLLBACK;
