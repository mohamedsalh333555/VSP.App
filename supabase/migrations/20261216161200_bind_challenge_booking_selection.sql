-- Versioned booking contract. Apply and verify on an isolated staging schema
-- before a matching client is released. Legacy clients are not changed here.
CREATE OR REPLACE FUNCTION public.create_bound_challenge_booking_atomic(
  p_challenge_code text,
  p_stadium_id text,
  p_start_time timestamptz,
  p_end_time timestamptz,
  p_payment_method text,
  p_rent_ball boolean,
  p_idempotency_key text,
  p_expected_player_team uuid,
  p_expected_opponent_team uuid
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_result jsonb;
  v_booking_id uuid;
BEGIN
  IF v_actor IS NULL THEN
    RETURN jsonb_build_object('success',false,'error','AUTH_REQUIRED');
  END IF;
  IF p_expected_player_team IS NULL OR p_expected_opponent_team IS NULL
     OR p_expected_player_team = p_expected_opponent_team
     OR nullif(btrim(p_idempotency_key),'') IS NULL
     OR nullif(btrim(p_challenge_code),'') IS NULL
     OR p_stadium_id IS NULL OR p_start_time IS NULL OR p_end_time IS NULL THEN
    RETURN jsonb_build_object('success',false,'error','CHALLENGE_SELECTION_CHANGED');
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.teams t
                 WHERE t.id = p_expected_player_team AND t.captain_id = v_actor) THEN
    RETURN jsonb_build_object('success',false,'error','CALLER_NOT_A_CAPTAIN');
  END IF;

  -- The legacy writer owns time/policy checks, code consumption and booking creation.
  -- Inspect its authoritative receipt before committing. Roll back its nested
  -- writes if the newly created or idempotently replayed booking was for a
  -- different context, instead of opening checkout for another team or slot.
  BEGIN
    v_result := public.create_challenge_booking_atomic(
      p_challenge_code,p_stadium_id,p_start_time,p_end_time,p_payment_method,p_rent_ball,p_idempotency_key
    );
    IF v_result ->> 'success' = 'false' THEN
      RETURN v_result;
    END IF;
    IF (v_result ->> 'success') IS DISTINCT FROM 'true' OR
       coalesce(v_result ->> 'booking_id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
      RAISE SQLSTATE 'PZ019';
    END IF;
    v_booking_id := (v_result ->> 'booking_id')::uuid;
    IF NOT EXISTS (SELECT 1 FROM public.bookings b
                   WHERE b.id = v_booking_id
                     AND b.user_id = v_actor AND b.booking_type = 'challenge'
                     AND b.stadium_id::text = p_stadium_id
                     AND b.start_time = p_start_time AND b.end_time = p_end_time
                     AND b.player_team_id = p_expected_player_team
                     AND b.opponent_team_id = p_expected_opponent_team) THEN
      RAISE SQLSTATE 'PZ019';
    END IF;
    RETURN v_result;
  EXCEPTION WHEN SQLSTATE 'PZ019' THEN
    RETURN jsonb_build_object('success',false,'error','CHALLENGE_SELECTION_CHANGED');
  END;
END;
$function$;
REVOKE ALL ON FUNCTION public.create_bound_challenge_booking_atomic(text,text,timestamptz,timestamptz,text,boolean,text,uuid,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_bound_challenge_booking_atomic(text,text,timestamptz,timestamptz,text,boolean,text,uuid,uuid) TO authenticated;
