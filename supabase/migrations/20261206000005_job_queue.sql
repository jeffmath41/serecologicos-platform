-- SERECOLOGICOS Platform · Migration 0005 · Persistent job queue (SPEC §12, ADR-006).
-- At-least-once semantics, atomic claim with FOR UPDATE SKIP LOCKED, lease + fencing token,
-- heartbeat, exponential backoff with jitter, cooperative cancellation. Only system.* test
-- job types; payloads are validated data, never code. Workers use the dedicated NOLOGIN role
-- sereco_worker (a login user inheriting it is created per environment), never human sessions.

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sereco_worker') THEN CREATE ROLE sereco_worker NOLOGIN; END IF;
END $$;

CREATE TABLE public.jobs (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL REFERENCES public.organizations(id) ON DELETE RESTRICT,
  project_id          uuid,
  job_type            text NOT NULL CHECK (job_type IN ('system.health_check', 'system.test_execution', 'system.test_failure', 'system.test_retry')),
  status              text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'running', 'completed', 'failed', 'cancelled')),
  priority            smallint NOT NULL DEFAULT 0 CHECK (priority BETWEEN -10 AND 10),
  payload             jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(payload) = 'object' AND pg_column_size(payload) <= 8192),
  result              jsonb CHECK (result IS NULL OR (jsonb_typeof(result) = 'object' AND pg_column_size(result) <= 8192)),
  attempts            integer NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  max_attempts        integer NOT NULL DEFAULT 3 CHECK (max_attempts BETWEEN 1 AND 10),
  idempotency_key     text CHECK (idempotency_key IS NULL OR length(idempotency_key) BETWEEN 8 AND 200),
  available_at        timestamptz NOT NULL DEFAULT now(),
  started_at          timestamptz,
  completed_at        timestamptz,
  heartbeat_at        timestamptz,
  lease_expires_at    timestamptz,
  worker_id           text,
  lease_token         uuid,
  created_by          uuid REFERENCES public.profiles(id) ON DELETE RESTRICT,
  error_code          text CHECK (error_code IS NULL OR error_code ~ '^[A-Z_]{1,60}$'),
  cancel_requested_at timestamptz,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (organization_id, project_id) REFERENCES public.projects (organization_id, id) ON DELETE RESTRICT,
  CONSTRAINT jobs_running_has_lease CHECK (status <> 'running' OR (lease_token IS NOT NULL AND lease_expires_at IS NOT NULL))
);
CREATE UNIQUE INDEX jobs_idempotency_key ON public.jobs (organization_id, job_type, idempotency_key) WHERE idempotency_key IS NOT NULL;
CREATE INDEX jobs_claim_idx ON public.jobs (status, available_at, priority DESC) WHERE status IN ('queued', 'running');
CREATE INDEX jobs_org_created_idx ON public.jobs (organization_id, created_at DESC);
CREATE INDEX jobs_created_by_idx ON public.jobs (created_by);
CREATE TRIGGER jobs_touch BEFORE UPDATE ON public.jobs FOR EACH ROW EXECUTE FUNCTION private.touch_updated_at();
CREATE TRIGGER jobs_tenant_immutable BEFORE UPDATE ON public.jobs FOR EACH ROW EXECUTE FUNCTION private.reject_tenant_change();

CREATE TABLE public.job_attempts (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id         uuid NOT NULL REFERENCES public.jobs(id) ON DELETE RESTRICT,
  attempt_number integer NOT NULL CHECK (attempt_number > 0),
  worker_id      text NOT NULL,
  lease_token    uuid NOT NULL,
  started_at     timestamptz NOT NULL DEFAULT clock_timestamp(),
  completed_at   timestamptz,
  status         text NOT NULL DEFAULT 'running' CHECK (status IN ('running', 'completed', 'failed', 'lease_expired', 'cancelled')),
  error_code     text,
  CONSTRAINT job_attempts_job_attempt_key UNIQUE (job_id, attempt_number)
);
CREATE TRIGGER job_attempts_no_delete BEFORE DELETE ON public.job_attempts FOR EACH ROW EXECUTE FUNCTION private.reject_modification();

CREATE TABLE public.worker_heartbeats (
  worker_id   text PRIMARY KEY CHECK (length(worker_id) BETWEEN 3 AND 100),
  last_seen   timestamptz NOT NULL DEFAULT clock_timestamp(),
  started_at  timestamptz NOT NULL DEFAULT clock_timestamp()
);

ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.worker_heartbeats ENABLE ROW LEVEL SECURITY;
CREATE POLICY jobs_select ON public.jobs FOR SELECT TO authenticated
  USING (private.has_permission(organization_id, 'job.read'));
CREATE POLICY job_attempts_select ON public.job_attempts FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.jobs j WHERE j.id = job_id AND private.has_permission(j.organization_id, 'job.read')));
CREATE POLICY worker_heartbeats_select ON public.worker_heartbeats FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.organization_memberships m WHERE m.user_id = auth.uid() AND m.status = 'active'
                 AND private.has_permission(m.organization_id, 'job.read')));
REVOKE ALL ON public.jobs, public.job_attempts, public.worker_heartbeats FROM anon, authenticated;
GRANT SELECT ON public.jobs, public.job_attempts, public.worker_heartbeats TO authenticated;

------------------------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION private.validate_job_payload(p_type text, p_payload jsonb) RETURNS boolean
LANGUAGE sql IMMUTABLE AS $$
  SELECT jsonb_typeof(p_payload) = 'object' AND pg_column_size(p_payload) <= 8192 AND CASE p_type
    WHEN 'system.health_check' THEN p_payload = '{}'::jsonb
    WHEN 'system.test_execution' THEN (SELECT bool_and(k IN ('value')) FROM jsonb_object_keys(p_payload) k) IS NOT FALSE
                                     AND (NOT p_payload ? 'value' OR (jsonb_typeof(p_payload->'value') = 'number'
                                          AND (p_payload->>'value')::numeric BETWEEN -1000000 AND 1000000))
    WHEN 'system.test_failure' THEN p_payload = '{}'::jsonb
    WHEN 'system.test_retry' THEN (SELECT bool_and(k IN ('succeed_on_attempt')) FROM jsonb_object_keys(p_payload) k) IS NOT FALSE
                                 AND (NOT p_payload ? 'succeed_on_attempt' OR (jsonb_typeof(p_payload->'succeed_on_attempt') = 'number'
                                      AND (p_payload->>'succeed_on_attempt')::int BETWEEN 1 AND 10))
    ELSE false END
$$;

-- Exponential backoff with full jitter: random in [0, min(cap, base * 2^attempt)] plus a 1 s floor.
CREATE OR REPLACE FUNCTION private.job_backoff(p_attempt integer) RETURNS interval
LANGUAGE sql VOLATILE AS $$
  SELECT make_interval(secs => 1 + random() * least(300, 2 * power(2, least(p_attempt, 16))))
$$;

CREATE OR REPLACE FUNCTION private.job_audit(p_job public.jobs, p_action text, p_actor_type text, p_after jsonb) RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = '' AS $$
  INSERT INTO public.audit_events (organization_id, project_id, actor_type, actor_id, action, resource_type, resource_id, after_data, source)
  VALUES (p_job.organization_id, p_job.project_id, p_actor_type,
          CASE WHEN p_actor_type = 'user' THEN auth.uid() END, p_action, 'job', p_job.id, p_after,
          CASE WHEN p_actor_type = 'user' THEN 'rpc' ELSE 'worker' END)
$$;

CREATE OR REPLACE FUNCTION private.worker_available(p_window interval DEFAULT interval '2 minutes') RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT EXISTS (SELECT 1 FROM public.worker_heartbeats WHERE last_seen > clock_timestamp() - p_window)
$$;

------------------------------------------------------------------------------------------
-- Human-facing RPCs (authenticated)
------------------------------------------------------------------------------------------

-- Refuses to enqueue when no worker is alive (T38): no job left waiting forever.
CREATE OR REPLACE FUNCTION public.enqueue_job(
  p_organization_id uuid, p_job_type text, p_payload jsonb DEFAULT '{}'::jsonb,
  p_idempotency_key text DEFAULT NULL, p_max_attempts integer DEFAULT 3, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_job public.jobs;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF NOT private.has_permission(p_organization_id, 'job.retry') THEN
    RETURN private.deny(p_organization_id, 'JOB.CREATE', 'PERMISSION_DENIED', NULL, p_request_id);
  END IF;
  IF p_job_type NOT IN ('system.health_check', 'system.test_execution', 'system.test_failure', 'system.test_retry')
     OR NOT private.validate_job_payload(p_job_type, coalesce(p_payload, 'null'::jsonb))
     OR p_max_attempts NOT BETWEEN 1 AND 10 THEN
    RETURN private.fail('VALIDATION_FAILED');
  END IF;
  IF NOT private.worker_available() THEN RETURN private.fail('WORKER_NOT_AVAILABLE'); END IF;

  INSERT INTO public.jobs (organization_id, job_type, payload, idempotency_key, max_attempts, created_by)
  VALUES (p_organization_id, p_job_type, p_payload, p_idempotency_key, p_max_attempts, auth.uid())
  ON CONFLICT (organization_id, job_type, idempotency_key) WHERE idempotency_key IS NOT NULL DO NOTHING
  RETURNING * INTO v_job;
  IF v_job.id IS NULL THEN
    SELECT * INTO v_job FROM public.jobs
    WHERE organization_id = p_organization_id AND job_type = p_job_type AND idempotency_key = p_idempotency_key;
    RETURN private.ok(jsonb_build_object('id', v_job.id, 'status', v_job.status, 'deduplicated', true));
  END IF;
  PERFORM private.job_audit(v_job, 'JOB.CREATED', 'user', jsonb_build_object('job_type', v_job.job_type));
  RETURN private.ok(jsonb_build_object('id', v_job.id, 'status', v_job.status, 'deduplicated', false));
END $$;

CREATE OR REPLACE FUNCTION public.cancel_job(p_job_id uuid, p_reason text, p_request_id uuid DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_job public.jobs;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF p_reason IS NULL OR length(btrim(p_reason)) < 5 THEN RETURN private.fail('REASON_REQUIRED'); END IF;
  SELECT * INTO v_job FROM public.jobs WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND OR NOT private.has_permission(v_job.organization_id, 'job.cancel') THEN
    RETURN private.deny(v_job.organization_id, 'JOB.CANCEL', 'NOT_FOUND', NULL, p_request_id);
  END IF;
  IF v_job.status = 'queued' THEN
    UPDATE public.jobs SET status = 'cancelled', completed_at = now() WHERE id = v_job.id RETURNING * INTO v_job;
    PERFORM private.job_audit(v_job, 'JOB.CANCELLED', 'user', jsonb_build_object('reason', btrim(p_reason)));
    RETURN private.ok(jsonb_build_object('status', 'cancelled'));
  ELSIF v_job.status = 'running' THEN
    -- Cooperative: not reported as cancelled until the worker confirms.
    UPDATE public.jobs SET cancel_requested_at = coalesce(cancel_requested_at, now()) WHERE id = v_job.id;
    RETURN private.ok(jsonb_build_object('status', 'cancel_requested'));
  END IF;
  RETURN private.fail('INVALID_TRANSITION');
END $$;

CREATE OR REPLACE FUNCTION public.retry_job(p_job_id uuid, p_reason text, p_request_id uuid DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_job public.jobs;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF p_reason IS NULL OR length(btrim(p_reason)) < 5 THEN RETURN private.fail('REASON_REQUIRED'); END IF;
  SELECT * INTO v_job FROM public.jobs WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND OR NOT private.has_permission(v_job.organization_id, 'job.retry') THEN
    RETURN private.deny(v_job.organization_id, 'JOB.RETRY', 'NOT_FOUND', NULL, p_request_id);
  END IF;
  IF v_job.status <> 'failed' THEN RETURN private.fail('INVALID_TRANSITION'); END IF;
  IF NOT private.worker_available() THEN RETURN private.fail('WORKER_NOT_AVAILABLE'); END IF;
  -- Attempt history is kept in job_attempts; the retry grants a fresh attempt budget.
  UPDATE public.jobs SET status = 'queued', max_attempts = attempts + max_attempts, available_at = now(),
    error_code = NULL, completed_at = NULL, worker_id = NULL, lease_token = NULL, lease_expires_at = NULL
  WHERE id = v_job.id RETURNING * INTO v_job;
  PERFORM private.job_audit(v_job, 'JOB.RETRIED', 'user', jsonb_build_object('reason', btrim(p_reason)));
  RETURN private.ok(jsonb_build_object('status', 'queued'));
END $$;

------------------------------------------------------------------------------------------
-- Worker RPCs (role sereco_worker only)
------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION private.worker_heartbeat(p_worker_id text) RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = '' AS $$
  INSERT INTO public.worker_heartbeats (worker_id) VALUES (p_worker_id)
  ON CONFLICT (worker_id) DO UPDATE SET last_seen = clock_timestamp()
$$;

CREATE OR REPLACE FUNCTION private.worker_stop(p_worker_id text) RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = '' AS $$
  DELETE FROM public.worker_heartbeats WHERE worker_id = p_worker_id
$$;

-- Claims one runnable job: queued and due, or running with an expired lease (recovery).
CREATE OR REPLACE FUNCTION private.claim_job(p_worker_id text, p_lease_seconds integer DEFAULT 30) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_job public.jobs;
  v_token uuid := gen_random_uuid();
BEGIN
  IF p_lease_seconds NOT BETWEEN 1 AND 600 THEN RAISE EXCEPTION 'invalid lease' USING ERRCODE = '22023'; END IF;
  PERFORM private.worker_heartbeat(p_worker_id);

  SELECT * INTO v_job FROM public.jobs
  WHERE (status = 'queued' AND available_at <= clock_timestamp())
     OR (status = 'running' AND lease_expires_at < clock_timestamp())
  ORDER BY priority DESC, available_at
  LIMIT 1
  FOR UPDATE SKIP LOCKED;
  IF NOT FOUND THEN RETURN NULL; END IF;

  IF v_job.status = 'running' THEN
    -- Lease expired: the previous attempt is closed; its token no longer fences anything.
    UPDATE public.job_attempts SET status = 'lease_expired', completed_at = clock_timestamp()
    WHERE job_id = v_job.id AND lease_token = v_job.lease_token AND status = 'running';
    IF v_job.attempts >= v_job.max_attempts THEN
      UPDATE public.jobs SET status = 'failed', error_code = 'LEASE_EXPIRED', completed_at = clock_timestamp(),
        lease_token = NULL, lease_expires_at = NULL WHERE id = v_job.id RETURNING * INTO v_job;
      PERFORM private.job_audit(v_job, 'JOB.FAILED', 'system', jsonb_build_object('error_code', 'LEASE_EXPIRED'));
      RETURN NULL;
    END IF;
  END IF;
  IF v_job.cancel_requested_at IS NOT NULL THEN
    UPDATE public.jobs SET status = 'cancelled', completed_at = clock_timestamp(), lease_token = NULL, lease_expires_at = NULL
    WHERE id = v_job.id RETURNING * INTO v_job;
    PERFORM private.job_audit(v_job, 'JOB.CANCELLED', 'system', '{}'::jsonb);
    RETURN NULL;
  END IF;

  UPDATE public.jobs SET status = 'running', attempts = attempts + 1, worker_id = p_worker_id,
    lease_token = v_token, lease_expires_at = clock_timestamp() + make_interval(secs => p_lease_seconds),
    heartbeat_at = clock_timestamp(), started_at = coalesce(started_at, clock_timestamp())
  WHERE id = v_job.id RETURNING * INTO v_job;
  INSERT INTO public.job_attempts (job_id, attempt_number, worker_id, lease_token)
  VALUES (v_job.id, v_job.attempts, p_worker_id, v_token);
  PERFORM private.job_audit(v_job, 'JOB.STARTED', 'system', jsonb_build_object('attempt', v_job.attempts, 'worker_id', p_worker_id));
  RETURN jsonb_build_object('id', v_job.id, 'job_type', v_job.job_type, 'payload', v_job.payload,
                            'attempt', v_job.attempts, 'max_attempts', v_job.max_attempts, 'lease_token', v_token);
END $$;

-- Returns 'ok', 'cancel_requested' or 'lease_lost'. Only the current lease holder can extend.
CREATE OR REPLACE FUNCTION private.heartbeat_job(p_job_id uuid, p_lease_token uuid, p_lease_seconds integer DEFAULT 30) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_job public.jobs;
BEGIN
  UPDATE public.jobs SET heartbeat_at = clock_timestamp(),
    lease_expires_at = clock_timestamp() + make_interval(secs => least(greatest(p_lease_seconds, 1), 600))
  WHERE id = p_job_id AND status = 'running' AND lease_token = p_lease_token AND lease_expires_at >= clock_timestamp()
  RETURNING * INTO v_job;
  IF NOT FOUND THEN RETURN 'lease_lost'; END IF;
  RETURN CASE WHEN v_job.cancel_requested_at IS NOT NULL THEN 'cancel_requested' ELSE 'ok' END;
END $$;

-- Fenced finish: a stale worker (old token or expired lease) cannot overwrite the outcome (T23).
CREATE OR REPLACE FUNCTION private.finish_job(
  p_job_id uuid, p_lease_token uuid, p_outcome text, p_result jsonb DEFAULT NULL,
  p_error_code text DEFAULT NULL, p_retryable boolean DEFAULT false
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_job public.jobs;
  v_new_status text;
BEGIN
  IF p_outcome NOT IN ('completed', 'failed', 'cancelled') THEN RAISE EXCEPTION 'invalid outcome' USING ERRCODE = '22023'; END IF;
  SELECT * INTO v_job FROM public.jobs
  WHERE id = p_job_id AND status = 'running' AND lease_token = p_lease_token AND lease_expires_at >= clock_timestamp()
  FOR UPDATE;
  IF NOT FOUND THEN RETURN 'lease_lost'; END IF;

  v_new_status := CASE
    WHEN p_outcome = 'failed' AND p_retryable AND v_job.attempts < v_job.max_attempts AND v_job.cancel_requested_at IS NULL THEN 'queued'
    ELSE p_outcome END;

  UPDATE public.job_attempts SET status = p_outcome, completed_at = clock_timestamp(), error_code = p_error_code
  WHERE job_id = v_job.id AND lease_token = p_lease_token;

  UPDATE public.jobs SET
    status = v_new_status,
    result = CASE WHEN p_outcome = 'completed' THEN p_result ELSE result END,
    error_code = CASE WHEN p_outcome = 'failed' THEN p_error_code ELSE NULL END,
    available_at = CASE WHEN v_new_status = 'queued' THEN clock_timestamp() + private.job_backoff(v_job.attempts) ELSE available_at END,
    completed_at = CASE WHEN v_new_status = 'queued' THEN NULL ELSE clock_timestamp() END,
    lease_token = NULL, lease_expires_at = NULL, worker_id = CASE WHEN v_new_status = 'queued' THEN NULL ELSE worker_id END
  WHERE id = v_job.id RETURNING * INTO v_job;

  PERFORM private.job_audit(v_job,
    CASE v_new_status WHEN 'completed' THEN 'JOB.COMPLETED' WHEN 'cancelled' THEN 'JOB.CANCELLED' WHEN 'queued' THEN 'JOB.FAILED' ELSE 'JOB.FAILED' END,
    'system', jsonb_build_object('attempt', v_job.attempts, 'error_code', p_error_code, 'requeued', v_new_status = 'queued'));
  RETURN v_new_status;
END $$;

REVOKE ALL ON ALL FUNCTIONS IN SCHEMA private FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.has_permission(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.can_access_project(uuid, uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.is_active_member(uuid) TO authenticated;
GRANT USAGE ON SCHEMA private TO sereco_worker;
GRANT EXECUTE ON FUNCTION private.worker_heartbeat(text), private.worker_stop(text), private.claim_job(text, integer),
  private.heartbeat_job(uuid, uuid, integer), private.finish_job(uuid, uuid, text, jsonb, text, boolean) TO sereco_worker;

REVOKE ALL ON FUNCTION public.enqueue_job(uuid, text, jsonb, text, integer, uuid), public.cancel_job(uuid, text, uuid),
  public.retry_job(uuid, text, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.enqueue_job(uuid, text, jsonb, text, integer, uuid), public.cancel_job(uuid, text, uuid),
  public.retry_job(uuid, text, uuid) TO authenticated;

-- Real worker state for the system page (job.read): computed by the database clock.
CREATE OR REPLACE FUNCTION public.worker_status(p_organization_id uuid) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT private.has_permission(p_organization_id, 'job.read') THEN
    RETURN private.fail('PERMISSION_DENIED');
  END IF;
  RETURN private.ok(jsonb_build_object(
    'available', private.worker_available(),
    'workers', (SELECT count(*) FROM public.worker_heartbeats WHERE last_seen > clock_timestamp() - interval '2 minutes')));
END $$;
REVOKE ALL ON FUNCTION public.worker_status(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.worker_status(uuid) TO authenticated;
