-- S-02 / §14 "Abuso": persistent per-user limits inside the database, also for direct RPC calls.
BEGIN;
\o /dev/null
INSERT INTO auth.users (id, email, email_confirmed_at) VALUES
  ('a7000000-0000-0000-0000-000000000001', 'guess@test.invalid', now()),
  ('a7000000-0000-0000-0000-000000000002', 'other7@test.invalid', now());
\o
DO $$ BEGIN
  ASSERT NOT has_function_privilege('authenticated', 'private.accept_invitation_impl(text, uuid)', 'EXECUTE'), 'impl not callable';
  ASSERT NOT has_function_privilege('authenticated', 'private.rate_limit_hit(text, integer, integer)', 'EXECUTE'), 'limiter not callable';
  ASSERT NOT has_table_privilege('authenticated', 'private.rate_limit_counters', 'DELETE'), 'counters not writable';
  ASSERT NOT has_function_privilege('anon', 'public.accept_invitation(text, uuid)', 'EXECUTE'), 'anon cannot call';
END $$;
SET LOCAL ROLE authenticated;
DO $$
DECLARE r jsonb; i int;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', 'a7000000-0000-0000-0000-000000000001', true);
  FOR i IN 1..10 LOOP
    r := public.accept_invitation(repeat('0', 64));
    ASSERT r->'error'->>'code' = 'INVITATION_INVALID', 'within limit: normal rejection';
  END LOOP;
  r := public.accept_invitation(repeat('0', 64));
  ASSERT r->'error'->>'code' = 'RATE_LIMITED', 'token guessing is throttled';
  BEGIN
    DELETE FROM private.rate_limit_counters;
    ASSERT false, 'counters must not be deletable';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  -- Limits are per user.
  PERFORM set_config('request.jwt.claim.sub', 'a7000000-0000-0000-0000-000000000002', true);
  r := public.accept_invitation(repeat('0', 64));
  ASSERT r->'error'->>'code' = 'INVITATION_INVALID', 'other user unaffected';
END $$;
RESET ROLE;
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.security_events WHERE actor_id = 'a7000000-0000-0000-0000-000000000001'
          AND sanitized_details->>'code' = 'RATE_LIMITED') = 1, 'throttling recorded';
END $$;
ROLLBACK;
