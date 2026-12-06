-- SERECOLOGICOS Platform · Migration 0004 · Audited, permission-checked audit export (T37/T45).
-- The export itself is recorded as an audit event in the same transaction that returns the rows.

CREATE OR REPLACE FUNCTION public.export_audit_events(
  p_organization_id uuid, p_from timestamptz, p_to timestamptz, p_project_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 5000, p_request_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_rows jsonb;
  v_count integer;
BEGIN
  IF auth.uid() IS NULL THEN RETURN private.fail('UNAUTHENTICATED'); END IF;
  IF NOT private.has_permission(p_organization_id, 'audit.export')
     OR NOT (CASE WHEN p_project_id IS NULL
                  THEN private.has_permission(p_organization_id, 'organization.scope.all_projects')
                  ELSE private.can_access_project(p_organization_id, p_project_id, 'audit.read') END) THEN
    RETURN private.deny(p_organization_id, 'AUDIT.EXPORT', 'PERMISSION_DENIED', NULL, p_request_id);
  END IF;
  IF p_from IS NULL OR p_to IS NULL OR p_to < p_from OR p_to - p_from > interval '366 days'
     OR p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 5000 THEN
    RETURN private.fail('VALIDATION_FAILED');
  END IF;

  SELECT coalesce(jsonb_agg(row_to_json(e) ORDER BY e.created_at), '[]'::jsonb), count(*)
  INTO v_rows, v_count
  FROM (
    SELECT a.created_at, a.action, a.actor_type, a.actor_id, a.project_id, a.resource_type, a.resource_id,
           a.reason, a.correlation_id
    FROM public.audit_events a
    WHERE a.organization_id = p_organization_id
      AND (p_project_id IS NULL OR a.project_id = p_project_id)
      AND a.created_at >= p_from AND a.created_at < p_to
    ORDER BY a.created_at
    LIMIT p_limit
  ) e;

  INSERT INTO public.audit_events (organization_id, project_id, actor_type, actor_id, action, resource_type,
    after_data, request_id, source)
  VALUES (p_organization_id, p_project_id, 'user', auth.uid(), 'AUDIT.EXPORTED', 'audit_export',
    jsonb_build_object('from', p_from, 'to', p_to, 'rows', v_count), p_request_id, 'rpc');

  RETURN private.ok(jsonb_build_object('rows', v_rows, 'count', v_count));
END $$;
REVOKE ALL ON FUNCTION public.export_audit_events(uuid, timestamptz, timestamptz, uuid, integer, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.export_audit_events(uuid, timestamptz, timestamptz, uuid, integer, uuid) TO authenticated;
