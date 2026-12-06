-- Only the current author may see the disposition of their own submission.
-- Keep moderator notes, IDs, timestamps and moderation workload private.
BEGIN;
CREATE INDEX stadium_review_submission_author_lookup
  ON public.stadium_review_submissions(user_id, stadium_id, submitted_at DESC, id DESC);
CREATE FUNCTION public.get_my_stadium_review_status(p_stadium_id uuid)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path TO pg_catalog, pg_temp
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION USING ERRCODE = '42501', MESSAGE = 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_stadium_id IS NULL THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'STADIUM_REQUIRED';
  END IF;
  SELECT s.status INTO v_status
  FROM public.stadium_review_submissions AS s
  WHERE s.user_id = v_user_id AND s.stadium_id = p_stadium_id
  ORDER BY (s.status = 'pending') DESC, s.submitted_at DESC, s.id DESC
  LIMIT 1;
  RETURN jsonb_build_object('review_status', COALESCE(v_status, 'none'));
END;
$function$;
REVOKE ALL ON FUNCTION public.get_my_stadium_review_status(uuid)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_my_stadium_review_status(uuid) TO authenticated;
COMMIT;
