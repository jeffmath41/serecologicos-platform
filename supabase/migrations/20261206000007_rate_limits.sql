-- Phase 01 (SPEC §14 "Abuso"): persistent per-user rate limits enforced inside the database,
-- so they also apply to direct PostgREST calls and work across serverless instances.
-- Sensitive RPCs keep their bodies; they are moved to the private schema and wrapped.

CREATE TABLE private.rate_limit_counters (
  actor_id     uuid NOT NULL,
  action       text NOT NULL,
  window_start timestamptz NOT NULL,
  hits         integer NOT NULL DEFAULT 1 CHECK (hits > 0),
  PRIMARY KEY (actor_id, action, window_start)
);
ALTER TABLE private.rate_limit_counters ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.rate_limit_counters FROM PUBLIC, anon, authenticated;

-- Fixed-window counter for the session user. Returns true while the call is within the limit.
-- Callers without a session are let through: the wrapped function rejects them itself.
CREATE OR REPLACE FUNCTION private.rate_limit_hit(p_action text, p_max integer, p_window_seconds integer)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_window timestamptz;
  v_hits integer;
BEGIN
  IF v_uid IS NULL THEN RETURN true; END IF;
  v_window := to_timestamp(floor(extract(epoch FROM clock_timestamp()) / p_window_seconds) * p_window_seconds);
  INSERT INTO private.rate_limit_counters AS c (actor_id, action, window_start)
  VALUES (v_uid, p_action, v_window)
  ON CONFLICT (actor_id, action, window_start) DO UPDATE SET hits = c.hits + 1
  RETURNING c.hits INTO v_hits;
  IF random() < 0.01 THEN
    DELETE FROM private.rate_limit_counters WHERE window_start < clock_timestamp() - interval '1 day';
  END IF;
  RETURN v_hits <= p_max;
END $$;

-- Move the original implementations out of the API surface.
ALTER FUNCTION public.accept_invitation(text, uuid) SET SCHEMA private;
ALTER FUNCTION private.accept_invitation(text, uuid) RENAME TO accept_invitation_impl;
ALTER FUNCTION public.create_invitation(uuid, text, text, integer, uuid) SET SCHEMA private;
ALTER FUNCTION private.create_invitation(uuid, text, text, integer, uuid) RENAME TO create_invitation_impl;
ALTER FUNCTION public.create_project(uuid, text, text, text, text, text, uuid) SET SCHEMA private;
ALTER FUNCTION private.create_project(uuid, text, text, text, text, text, uuid) RENAME TO create_project_impl;
ALTER FUNCTION public.export_audit_events(uuid, timestamptz, timestamptz, uuid, integer, uuid) SET SCHEMA private;
ALTER FUNCTION private.export_audit_events(uuid, timestamptz, timestamptz, uuid, integer, uuid) RENAME TO export_audit_events_impl;
ALTER FUNCTION public.enqueue_job(uuid, text, jsonb, text, integer, uuid) SET SCHEMA private;
ALTER FUNCTION private.enqueue_job(uuid, text, jsonb, text, integer, uuid) RENAME TO enqueue_job_impl;

REVOKE ALL ON FUNCTION
  private.accept_invitation_impl(text, uuid),
  private.create_invitation_impl(uuid, text, text, integer, uuid),
  private.create_project_impl(uuid, text, text, text, text, text, uuid),
  private.export_audit_events_impl(uuid, timestamptz, timestamptz, uuid, integer, uuid),
  private.enqueue_job_impl(uuid, text, jsonb, text, integer, uuid),
  private.rate_limit_hit(text, integer, integer)
FROM PUBLIC, anon, authenticated;

-- Limits (per user): invitation acceptance 10 / 15 min (token guessing), invitations 30 / h,
-- project creation 30 / h, audit export 20 / h, job enqueue 60 / h.
CREATE OR REPLACE FUNCTION public.accept_invitation(p_token text, p_request_id uuid DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF NOT private.rate_limit_hit('USER.ACCEPT_INVITATION', 10, 900) THEN
    RETURN private.deny(NULL, 'USER.ACCEPT_INVITATION', 'RATE_LIMITED', NULL, p_request_id);
  END IF;
  RETURN private.accept_invitation_impl(p_token, p_request_id);
END $$;

CREATE OR REPLACE FUNCTION public.create_invitation(
  p_organization_id uuid, p_email text, p_role_code text, p_valid_hours integer DEFAULT 72, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF NOT private.rate_limit_hit('USER.INVITE', 30, 3600) THEN
    RETURN private.deny(p_organization_id, 'USER.INVITE', 'RATE_LIMITED', NULL, p_request_id);
  END IF;
  RETURN private.create_invitation_impl(p_organization_id, p_email, p_role_code, p_valid_hours, p_request_id);
END $$;

CREATE OR REPLACE FUNCTION public.create_project(
  p_organization_id uuid, p_code text, p_name text, p_project_type text,
  p_description text DEFAULT NULL, p_location text DEFAULT NULL, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF NOT private.rate_limit_hit('PROJECT.CREATE', 30, 3600) THEN
    RETURN private.deny(p_organization_id, 'PROJECT.CREATE', 'RATE_LIMITED', NULL, p_request_id);
  END IF;
  RETURN private.create_project_impl(p_organization_id, p_code, p_name, p_project_type, p_description, p_location, p_request_id);
END $$;

CREATE OR REPLACE FUNCTION public.export_audit_events(
  p_organization_id uuid, p_from timestamptz, p_to timestamptz, p_project_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 5000, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF NOT private.rate_limit_hit('AUDIT.EXPORT', 20, 3600) THEN
    RETURN private.deny(p_organization_id, 'AUDIT.EXPORT', 'RATE_LIMITED', NULL, p_request_id);
  END IF;
  RETURN private.export_audit_events_impl(p_organization_id, p_from, p_to, p_project_id, p_limit, p_request_id);
END $$;

CREATE OR REPLACE FUNCTION public.enqueue_job(
  p_organization_id uuid, p_job_type text, p_payload jsonb DEFAULT '{}'::jsonb,
  p_idempotency_key text DEFAULT NULL, p_max_attempts integer DEFAULT 3, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF NOT private.rate_limit_hit('JOB.CREATE', 60, 3600) THEN
    RETURN private.deny(p_organization_id, 'JOB.CREATE', 'RATE_LIMITED', NULL, p_request_id);
  END IF;
  RETURN private.enqueue_job_impl(p_organization_id, p_job_type, p_payload, p_idempotency_key, p_max_attempts, p_request_id);
END $$;

REVOKE ALL ON FUNCTION
  public.accept_invitation(text, uuid),
  public.create_invitation(uuid, text, text, integer, uuid),
  public.create_project(uuid, text, text, text, text, text, uuid),
  public.export_audit_events(uuid, timestamptz, timestamptz, uuid, integer, uuid),
  public.enqueue_job(uuid, text, jsonb, text, integer, uuid)
FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION
  public.accept_invitation(text, uuid),
  public.create_invitation(uuid, text, text, integer, uuid),
  public.create_project(uuid, text, text, text, text, text, uuid),
  public.export_audit_events(uuid, timestamptz, timestamptz, uuid, integer, uuid),
  public.enqueue_job(uuid, text, jsonb, text, integer, uuid)
TO authenticated;
