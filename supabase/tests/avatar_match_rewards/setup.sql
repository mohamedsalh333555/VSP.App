create schema auth;
create function auth.uid() returns uuid language sql stable as
$$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
grant usage on schema auth to authenticated;
grant execute on function auth.uid() to authenticated;
create table public.teams(id uuid primary key, captain_id uuid);
create table public.team_members(team_id uuid, user_id uuid, joined_at timestamptz);
create table public.player_avatar_configs(user_id uuid primary key, configuration jsonb);
create table public.bookings (
  id uuid primary key, booking_type text, status text, is_paid boolean,
  payment_status text, end_time timestamptz, player_team_id uuid, opponent_team_id uuid,
  match_result_status text, result_submitted_by_team_id uuid, pending_outcome text,
  final_outcome text, requires_admin_intervention boolean, updated_at timestamptz,
  gamification_summary jsonb
);
CREATE OR REPLACE FUNCTION public.submit_challenge_result_atomic(p_booking_id uuid, p_team_id uuid, p_outcome text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id uuid := auth.uid();
  v_booking record;
  v_team record;
  v_now timestamptz := timezone('utc', now());
  v_existing_team uuid;
  v_existing_outcome text;
  v_updated_summary jsonb;
BEGIN
  IF v_caller_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'AUTHENTICATION_REQUIRED');
  END IF;
  IF p_outcome NOT IN ('homeWin', 'draw', 'awayWin') THEN
    RETURN jsonb_build_object('success', false, 'error', 'INVALID_OUTCOME');
  END IF;

  PERFORM set_config('vsp.system_override', 'true', true);

  SELECT * INTO v_booking FROM public.bookings WHERE id = p_booking_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'BOOKING_NOT_FOUND');
  END IF;
  IF v_booking.booking_type <> 'challenge' THEN
    RETURN jsonb_build_object('success', false, 'error', 'NOT_A_CHALLENGE');
  END IF;
  IF v_booking.status = 'cancelled' THEN
    RETURN jsonb_build_object('success', false, 'error', 'BOOKING_CANCELLED');
  END IF;
  IF v_booking.status NOT IN ('confirmed', 'completed')
     OR COALESCE(v_booking.is_paid, false) IS NOT TRUE
     OR COALESCE(v_booking.payment_status, '') <> 'paid' THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'CHALLENGE_PAYMENT_REQUIRED',
      'message', 'لا يمكن اعتماد نتيجة التحدي قبل إتمام سداد قيمة الحجز إلكترونياً.'
    );
  END IF;
  IF v_booking.end_time > v_now THEN
    RETURN jsonb_build_object('success', false, 'error', 'MATCH_NOT_FINISHED');
  END IF;
  IF p_team_id NOT IN (v_booking.player_team_id, v_booking.opponent_team_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'TEAM_NOT_IN_BOOKING');
  END IF;

  SELECT * INTO v_team FROM public.teams WHERE id = p_team_id;
  IF NOT FOUND OR v_team.captain_id IS DISTINCT FROM v_caller_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'CAPTAIN_ONLY');
  END IF;

  IF v_booking.match_result_status = 'confirmed' THEN
    RETURN jsonb_build_object('success', false, 'error', 'RESULT_ALREADY_FINALIZED');
  END IF;

  v_existing_team := v_booking.result_submitted_by_team_id;
  v_existing_outcome := v_booking.pending_outcome;

  IF v_existing_team IS NULL OR v_existing_team = p_team_id THEN
    UPDATE public.bookings SET
      pending_outcome = p_outcome,
      result_submitted_by_team_id = p_team_id,
      match_result_status = 'waitingOpponent',
      requires_admin_intervention = false,
      final_outcome = NULL,
      updated_at = v_now
    WHERE id = p_booking_id;
    RETURN jsonb_build_object(
      'success', true, 'state', 'waitingOpponent', 'finalized', false,
      'pending_outcome', p_outcome, 'submitted_by_team_id', p_team_id
    );
  END IF;

  IF v_existing_outcome = p_outcome THEN
    UPDATE public.bookings SET
      final_outcome = p_outcome,
      match_result_status = 'confirmed',
      status = 'completed',
      requires_admin_intervention = false,
      pending_outcome = NULL,
      result_submitted_by_team_id = NULL,
      updated_at = v_now
    WHERE id = p_booking_id
    RETURNING gamification_summary INTO v_updated_summary;

    RETURN jsonb_build_object(
      'success', true, 'state', 'confirmed', 'finalized', true,
      'final_outcome', p_outcome, 'gamification_summary', v_updated_summary
    );
  END IF;

  UPDATE public.bookings SET
    pending_outcome = p_outcome,
    result_submitted_by_team_id = p_team_id,
    match_result_status = 'waitingOpponent',
    requires_admin_intervention = false,
    final_outcome = NULL,
    updated_at = v_now
  WHERE id = p_booking_id;

  RETURN jsonb_build_object(
    'success', true, 'state', 'mismatch', 'finalized', false,
    'error', 'RESULT_MISMATCH', 'latest_outcome', p_outcome,
    'latest_submitted_by_team_id', p_team_id
  );
END;
$function$
;
