-- Without membership, authenticated users see nothing and cannot write directly; anon has no access.
BEGIN;
INSERT INTO public.organizations (name, slug, country_code, currency) VALUES ('Org', 'org', 'CO', 'COP');

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000a1', true) \g /dev/null
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.organizations) = 0, 'non-member sees organizations';
  BEGIN
    INSERT INTO public.permissions (code, description) VALUES ('x.y', 'fabricated');
    RAISE EXCEPTION 'authenticated could insert permissions';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    UPDATE public.organizations SET name = 'x';
    RAISE EXCEPTION 'authenticated could update organizations';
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
