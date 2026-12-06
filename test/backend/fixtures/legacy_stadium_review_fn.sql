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
  v_name            text;
  v_image           text;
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

  IF p_rating < 1 OR p_rating > 5 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rating must be between 1 and 5');
  END IF;

  SELECT owner_id INTO v_stadium_owner FROM public.stadiums WHERE id = p_stadium_id;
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

  -- Pull canonical identity from public.users with fallback to parameters
  SELECT COALESCE(nullif(trim(name), ''), nullif(trim(p_user_name), ''), 'لاعب'),
         COALESCE(profile_image_url, nullif(trim(p_user_image_url), ''), '')
  INTO v_name, v_image
  FROM public.users
  WHERE id = p_user_id;

  INSERT INTO public.reviews (
    stadium_id, user_id, user_name, user_image_url, rating, review_text, created_at
  ) VALUES (
    p_stadium_id, p_user_id, v_name, v_image, p_rating, trim(COALESCE(p_comment, '')), timezone('utc', now())
  )
  ON CONFLICT (stadium_id, user_id)
  DO UPDATE SET
    rating = EXCLUDED.rating,
    review_text = EXCLUDED.review_text,
    user_name = EXCLUDED.user_name,
    user_image_url = EXCLUDED.user_image_url,
    created_at = timezone('utc', now());

  -- Recalculate stadium aggregate rating & reviews_count
  UPDATE public.stadiums
  SET rating = (SELECT round(avg(r.rating)::numeric, 1) FROM public.reviews r WHERE r.stadium_id = p_stadium_id),
      reviews_count = (SELECT count(*) FROM public.reviews r WHERE r.stadium_id = p_stadium_id),
      updated_at = timezone('utc', now())
  WHERE id = p_stadium_id;

  RETURN jsonb_build_object('success', true, 'stadium_id', p_stadium_id, 'rating', p_rating);
END;
$$;

REVOKE ALL ON FUNCTION public.submit_stadium_review_atomic(uuid, uuid, integer, text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_stadium_review_atomic(uuid, uuid, integer, text, text, text) TO authenticated, service_role;
