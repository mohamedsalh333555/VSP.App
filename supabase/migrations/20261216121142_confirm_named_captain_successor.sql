-- Preview only the current captain's own departure; no contact data is returned.
-- The write wrapper rolls back if the actual successor was not the one approved.
CREATE OR REPLACE FUNCTION public.preview_team_captain_departure(p_team_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_governorate text;
  v_successor uuid;
  v_display_name text;
BEGIN
  IF v_actor IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'team_role_changed');
  END IF;
  SELECT t.governorate INTO v_governorate
  FROM public.teams t JOIN public.team_members m
    ON m.team_id = t.id AND m.user_id = v_actor
  WHERE t.id = p_team_id AND t.captain_id = v_actor;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'team_role_changed');
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.bookings
    WHERE status = 'confirmed'
      AND (player_team_id = p_team_id OR opponent_team_id = p_team_id)
      AND end_time > now()
  ) OR EXISTS (
    SELECT 1 FROM public.championships
    WHERE status IN ('open', 'ongoing')
      AND p_team_id::text = ANY(coalesce(joined_teams, ARRAY[]::text[]))
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'active_match_or_tournament_error');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.team_members WHERE team_id = p_team_id AND user_id <> v_actor) THEN
    RETURN jsonb_build_object('success', false, 'error', 'team_last_member');
  END IF;
  SELECT u.id, nullif(btrim(u.name), '') INTO v_successor, v_display_name
  FROM public.team_members m JOIN public.users u ON u.id = m.user_id
  WHERE m.team_id = p_team_id AND m.user_id <> v_actor
    AND NOT coalesce(u.is_blocked, false)
    AND nullif(btrim(u.governorate), '') IS NOT NULL
    AND lower(btrim(u.governorate)) = lower(btrim(v_governorate))
  ORDER BY m.joined_at ASC NULLS LAST, m.user_id ASC LIMIT 1;
  IF NOT FOUND OR v_display_name IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'team_no_eligible_successor');
  END IF;
  RETURN jsonb_build_object('success', true, 'successor_id', v_successor, 'successor_name', v_display_name);
END;
$function$;

CREATE OR REPLACE FUNCTION public.confirm_team_captain_departure(p_team_id uuid, p_expected_successor uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_receipt jsonb;
BEGIN
  IF v_actor IS NULL OR p_expected_successor IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'team_role_changed');
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(v_actor::text, 740125));
  PERFORM 1 FROM public.teams WHERE id = p_team_id AND captain_id = v_actor FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'team_role_changed');
  END IF;
  v_receipt := public.preview_team_captain_departure(p_team_id);
  IF v_receipt->>'success' <> 'true' THEN RETURN v_receipt; END IF;
  IF (v_receipt->>'successor_id')::uuid IS DISTINCT FROM p_expected_successor THEN
    RETURN jsonb_build_object('success', false, 'error', 'team_successor_changed');
  END IF;

  -- Even a concurrent profile eligibility change must not silently hand over
  -- to a different player. This subtransaction reverts the whole removal if
  -- the existing authoritative writer reports any different successor.
  BEGIN
    v_receipt := public.remove_team_member_atomic(p_team_id, v_actor);
    IF v_receipt->>'success' = 'true' AND
        ((v_receipt->>'new_captain_id')::uuid IS DISTINCT FROM p_expected_successor
         OR v_receipt->>'team_disbanded' IS DISTINCT FROM 'false') THEN
      RAISE SQLSTATE 'PZ001';
    END IF;
  EXCEPTION WHEN SQLSTATE 'PZ001' THEN
    RETURN jsonb_build_object('success', false, 'error', 'team_successor_changed');
  END;
  RETURN v_receipt;
END;
$function$;

REVOKE ALL ON FUNCTION public.preview_team_captain_departure(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.confirm_team_captain_departure(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.preview_team_captain_departure(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.confirm_team_captain_departure(uuid, uuid) TO authenticated;
