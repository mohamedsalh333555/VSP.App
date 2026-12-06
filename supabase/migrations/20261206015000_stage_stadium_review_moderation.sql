-- Review-only; preserves existing published reviews and aggregates until a new explicit moderation action.
BEGIN;
CREATE TABLE public.stadium_review_submissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  stadium_id uuid NOT NULL REFERENCES public.stadiums(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  rating integer NOT NULL CHECK (rating BETWEEN 1 AND 5),
  review_text text NOT NULL CHECK (char_length(review_text)<=2000),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected')),
  submitted_at timestamptz NOT NULL DEFAULT now(),
  moderated_at timestamptz,
  moderator_id uuid,
  rejection_reason text CHECK (char_length(rejection_reason)<=400),
  CHECK ((status='pending') = (moderated_at IS NULL)),
  CHECK ((status='rejected') = (rejection_reason IS NOT NULL))
);
CREATE UNIQUE INDEX stadium_review_one_pending_per_author
  ON public.stadium_review_submissions(stadium_id,user_id) WHERE status='pending';
CREATE INDEX stadium_review_pending_order
  ON public.stadium_review_submissions(submitted_at,id) WHERE status='pending';
ALTER TABLE public.stadium_review_submissions ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.stadium_review_submissions FROM PUBLIC,anon,authenticated,service_role;

CREATE OR REPLACE FUNCTION public.submit_stadium_review_atomic(
  p_stadium_id uuid,
  p_user_id uuid,
  p_rating integer,
  p_comment text DEFAULT NULL,
  p_user_name text DEFAULT NULL,
  p_user_image_url text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_service_role boolean := (COALESCE(auth.jwt() ->> 'role', '') = 'service_role');
  v_caller_id       uuid := auth.uid();
  v_stadium_owner   uuid;
  v_submission      uuid;
  v_has_completed   boolean := false;
BEGIN
  IF p_stadium_id IS NULL OR p_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'بيانات التقييم غير مكتملة.');
  END IF;

  -- Strict Authorization: Caller must be the reviewing user or service role
  IF NOT v_is_service_role THEN
    IF v_caller_id IS NULL THEN
      RETURN jsonb_build_object('success', false, 'error', 'AUTHENTICATION_REQUIRED');
    END IF;

    IF p_user_id IS DISTINCT FROM v_caller_id THEN
      RETURN jsonb_build_object('success', false, 'error', 'UNAUTHORIZED');
    END IF;
  END IF;

  IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rating must be between 1 and 5');
  END IF;

  SELECT owner_id INTO v_stadium_owner FROM public.stadiums WHERE id = p_stadium_id FOR UPDATE;
  IF v_stadium_owner IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'الملعب غير موجود.');
  END IF;

  IF v_stadium_owner = p_user_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'cannot_review_own_stadium');
  END IF;

  -- Authoritative check: User must have an actually completed booking at this stadium
  SELECT EXISTS (
    SELECT 1 FROM public.bookings b
    WHERE b.stadium_id = p_stadium_id
      AND b.status = 'completed'
      AND (
        b.created_by_user_id = p_user_id
        OR b.user_id = p_user_id
        OR (b.joined_user_ids IS NOT NULL AND p_user_id = ANY(b.joined_user_ids))
        OR EXISTS (SELECT 1 FROM public.booking_players bp WHERE bp.booking_id = b.id AND bp.user_id = p_user_id)
      )
  ) INTO v_has_completed;

  IF NOT v_has_completed THEN
    RETURN jsonb_build_object('success', false, 'error', 'must_have_completed_booking');
  END IF;

  IF char_length(COALESCE(p_comment,'')) > 2000 THEN
    RETURN jsonb_build_object('success',false,'error','REVIEW_TOO_LONG');
  END IF;
  INSERT INTO public.stadium_review_submissions (stadium_id,user_id,rating,review_text)
  VALUES(p_stadium_id,p_user_id,p_rating,trim(COALESCE(p_comment,'')))
  ON CONFLICT (stadium_id,user_id) WHERE status='pending'
  DO UPDATE SET id=gen_random_uuid(),rating=EXCLUDED.rating,review_text=EXCLUDED.review_text,submitted_at=now()
  RETURNING id INTO v_submission;
  RETURN jsonb_build_object('success',true,'stadium_id',p_stadium_id,'rating',p_rating,
                           'review_status','pending','submission_id',v_submission);
END;
$$;

REVOKE ALL ON FUNCTION public.submit_stadium_review_atomic(uuid,uuid,integer,text,text,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.submit_stadium_review_atomic(uuid,uuid,integer,text,text,text) TO authenticated,service_role;

CREATE FUNCTION public.admin_list_pending_stadium_reviews(p_limit integer DEFAULT 50)
RETURNS SETOF public.stadium_review_submissions LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path TO 'pg_catalog','public','pg_temp' AS $$
BEGIN
  PERFORM public.require_active_admin_actor();
  RETURN QUERY SELECT s.* FROM public.stadium_review_submissions s
    WHERE s.status='pending' ORDER BY s.submitted_at,s.id LIMIT GREATEST(1,LEAST(COALESCE(p_limit,50),100));
END;
$$;

CREATE FUNCTION public.admin_moderate_stadium_review(p_submission_id uuid,p_approve boolean,p_reason text DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'pg_catalog','public','pg_temp' AS $$
DECLARE
  v_venue uuid;
  v_row public.stadium_review_submissions%ROWTYPE;
  v_name text;
  v_image text;
  v_reason text := NULLIF(btrim(COALESCE(p_reason,'')),'');
BEGIN
  PERFORM public.require_active_admin_actor();
  IF p_approve IS NULL OR (NOT p_approve AND (v_reason IS NULL OR char_length(v_reason)>400)) THEN
    RETURN jsonb_build_object('success',false,'error','INVALID_MODERATION_DECISION');
  END IF;
  SELECT s.stadium_id INTO v_venue FROM public.stadium_review_submissions s WHERE s.id=p_submission_id;
  IF NOT FOUND THEN RETURN jsonb_build_object('success',false,'error','REVIEW_SUBMISSION_NOT_FOUND'); END IF;
  -- Same venue lock as submit; no stale approval after an edit or lost aggregate update.
  PERFORM 1 FROM public.stadiums WHERE id=v_venue FOR UPDATE;
  SELECT s.* INTO v_row FROM public.stadium_review_submissions s
  WHERE s.id=p_submission_id AND s.stadium_id=v_venue FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success',false,'error','REVIEW_SUBMISSION_CHANGED'); END IF;
  IF v_row.status<>'pending' THEN
    RETURN jsonb_build_object('success',false,'error','REVIEW_ALREADY_DECIDED','status',v_row.status);
  END IF;
  IF p_approve THEN
    SELECT COALESCE(NULLIF(btrim(u.name),''),'لاعب'),COALESCE(u.profile_image_url,'')
    INTO STRICT v_name,v_image FROM public.users u WHERE u.id=v_row.user_id;
    INSERT INTO public.reviews(stadium_id,user_id,user_name,user_image_url,rating,review_text,created_at)
    VALUES(v_row.stadium_id,v_row.user_id,v_name,v_image,v_row.rating,v_row.review_text,timezone('utc',now()))
    ON CONFLICT(stadium_id,user_id) DO UPDATE SET
      user_name=EXCLUDED.user_name,user_image_url=EXCLUDED.user_image_url,
      rating=EXCLUDED.rating,review_text=EXCLUDED.review_text,created_at=EXCLUDED.created_at;
    UPDATE public.stadiums
      SET rating=(SELECT round(avg(r.rating)::numeric,1) FROM public.reviews r WHERE r.stadium_id=v_venue),
          reviews_count=(SELECT count(*) FROM public.reviews r WHERE r.stadium_id=v_venue),
          updated_at=timezone('utc',now()) WHERE id=v_venue;
  END IF;
  UPDATE public.stadium_review_submissions SET status=CASE WHEN p_approve THEN 'approved' ELSE 'rejected' END,
    moderated_at=now(),moderator_id=auth.uid(),rejection_reason=CASE WHEN p_approve THEN NULL ELSE v_reason END WHERE id=p_submission_id;
  RETURN jsonb_build_object('success',true,'status',CASE WHEN p_approve THEN 'approved' ELSE 'rejected' END);
END;
$$;
REVOKE ALL ON FUNCTION public.admin_list_pending_stadium_reviews(integer),
  public.admin_moderate_stadium_review(uuid,boolean,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.admin_list_pending_stadium_reviews(integer),
  public.admin_moderate_stadium_review(uuid,boolean,text) TO authenticated,service_role;
COMMIT;
