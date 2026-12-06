-- Strongest Team: event-specific team capacity; 5 players per team unchanged.
-- Apply only to an isolated verified schema before rolling out both clients.
BEGIN;
ALTER TABLE public.strongest_team_events
  DROP CONSTRAINT strongest_team_events_max_teams_check,
  ADD CONSTRAINT strongest_team_events_max_teams_check CHECK (max_teams > 0);
ALTER TABLE public.strongest_team_participants
  DROP CONSTRAINT strongest_team_participants_final_rank_check,
  ADD CONSTRAINT strongest_team_participants_final_rank_check CHECK (final_rank >= 1);

-- Exact computed field for PostgREST. Counts only confirmed teams with existing RLS.
CREATE FUNCTION public.confirmed_team_count(event public.strongest_team_events)
RETURNS integer LANGUAGE sql STABLE SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $count$
  SELECT count(*)::integer
  FROM public.strongest_team_participants p
  WHERE p.event_id = event.id AND p.registration_status = 'confirmed';
$count$;

-- The event's UPDATE row lock is also the serialization lock held by both RPCs.
-- Do not allow reducing a limit below seats already confirmed.
CREATE FUNCTION public.validate_strongest_team_capacity_update()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path TO 'public', 'pg_temp'
AS $guard$
BEGIN
  IF NEW.max_teams IS DISTINCT FROM OLD.max_teams
     AND NEW.max_teams < public.confirmed_team_count(OLD) THEN
    RAISE EXCEPTION 'STRONGEST_TEAM_CAPACITY_BELOW_CONFIRMED' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$guard$;
CREATE TRIGGER strongest_team_capacity_update_guard
BEFORE UPDATE OF max_teams ON public.strongest_team_events
FOR EACH ROW EXECUTE FUNCTION public.validate_strongest_team_capacity_update();

CREATE OR REPLACE FUNCTION public.join_strongest_team_event_atomic(p_event_id uuid, p_team_id uuid, p_selected_player_ids uuid[], p_goalkeeper_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller uuid := auth.uid();
  v_event  RECORD;
  v_team   RECORD;
  v_cnt    int;
  v_order_ref text;
  v_order_id  uuid;
BEGIN
  IF v_caller IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'UNAUTHORIZED'); END IF;

  SELECT * INTO v_event FROM public.strongest_team_events WHERE id = p_event_id FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success', false, 'error', 'EVENT_NOT_FOUND'); END IF;
  IF v_event.status <> 'registration_open' THEN
    RETURN jsonb_build_object('success', false, 'error', 'REGISTRATION_CLOSED');
  END IF;

  SELECT * INTO v_team FROM public.teams WHERE id = p_team_id;
  IF NOT FOUND OR v_team.captain_id IS DISTINCT FROM v_caller THEN
    RETURN jsonb_build_object('success', false, 'error', 'CAPTAIN_ONLY');
  END IF;

  IF cardinality(p_selected_player_ids) <> 5 THEN
    RETURN jsonb_build_object('success', false, 'error', 'EXACTLY_5_PLAYERS_REQUIRED');
  END IF;
  IF (SELECT count(DISTINCT x) FROM unnest(p_selected_player_ids) x) <> 5 THEN
    RETURN jsonb_build_object('success', false, 'error', 'DUPLICATE_PLAYERS');
  END IF;
  IF NOT (p_goalkeeper_user_id = ANY(p_selected_player_ids)) THEN
    RETURN jsonb_build_object('success', false, 'error', 'GOALKEEPER_MUST_BE_IN_5');
  END IF;
  IF EXISTS (
    SELECT 1 FROM unnest(p_selected_player_ids) uid
    WHERE NOT EXISTS (SELECT 1 FROM public.team_members tm WHERE tm.team_id = p_team_id AND tm.user_id = uid)
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'PLAYERS_MUST_BE_TEAM_MEMBERS');
  END IF;

  IF EXISTS (SELECT 1 FROM public.strongest_team_participants WHERE event_id = p_event_id AND team_id = p_team_id AND registration_status = 'confirmed') THEN
    RETURN jsonb_build_object('success', false, 'error', 'ALREADY_REGISTERED');
  END IF;

  SELECT count(*) INTO v_cnt FROM public.strongest_team_participants WHERE event_id = p_event_id AND registration_status = 'confirmed';
  IF v_cnt >= v_event.max_teams THEN
    RETURN jsonb_build_object('success', false, 'error', 'EVENT_FULL');
  END IF;

  IF COALESCE(v_event.entry_fee_egp, 0) > 0 THEN
    v_order_ref := 'STRONGEST_' || replace(gen_random_uuid()::text, '-', '');
    INSERT INTO public.strongest_team_orders (
      order_reference, event_id, team_id, captain_user_id, selected_player_ids, goalkeeper_user_id, amount
    ) VALUES (
      v_order_ref, p_event_id, p_team_id, v_caller, p_selected_player_ids, p_goalkeeper_user_id, v_event.entry_fee_egp
    ) RETURNING id INTO v_order_id;
    RETURN jsonb_build_object('success', true, 'requires_payment', true, 'order_reference', v_order_ref, 'order_id', v_order_id, 'amount', v_event.entry_fee_egp);
  END IF;

  INSERT INTO public.strongest_team_participants (
    event_id, team_id, captain_id, selected_player_ids, goalkeeper_user_id, fee_snapshot_egp, payment_status, registration_status
  ) VALUES (
    p_event_id, p_team_id, v_caller, p_selected_player_ids, p_goalkeeper_user_id, 0, 'exempt', 'confirmed'
  );

  RETURN jsonb_build_object('success', true, 'requires_payment', false);
END;
$function$;

CREATE OR REPLACE FUNCTION public.confirm_strongest_team_payment_atomic(p_order_reference text, p_paymob_txn_id text, p_paymob_order_id text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_order RECORD;
  v_cnt   int;
  v_max_teams int;
BEGIN
  SELECT * INTO v_order FROM public.strongest_team_orders WHERE order_reference = p_order_reference FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success', false, 'error', 'ORDER_NOT_FOUND'); END IF;
  IF v_order.payment_status = 'paid' THEN RETURN jsonb_build_object('success', true, 'already_paid', true); END IF;

  SELECT max_teams INTO v_max_teams FROM public.strongest_team_events WHERE id = v_order.event_id FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success', false, 'error', 'EVENT_NOT_FOUND'); END IF;
  SELECT count(*) INTO v_cnt FROM public.strongest_team_participants WHERE event_id = v_order.event_id AND registration_status = 'confirmed';
  IF v_cnt >= v_max_teams THEN
    RETURN jsonb_build_object('success', false, 'error', 'EVENT_FULL_REFUND_NEEDED');
  END IF;

  UPDATE public.strongest_team_orders
  SET payment_status = 'paid', paymob_txn_id = p_paymob_txn_id, paymob_order_id = COALESCE(p_paymob_order_id, paymob_order_id), updated_at = now()
  WHERE id = v_order.id;

  INSERT INTO public.strongest_team_participants (
    event_id, team_id, captain_id, selected_player_ids, goalkeeper_user_id,
    fee_snapshot_egp, payment_status, registration_status
  ) VALUES (
    v_order.event_id, v_order.team_id, v_order.captain_user_id, v_order.selected_player_ids, v_order.goalkeeper_user_id,
    v_order.amount, 'paid', 'confirmed'
  ) ON CONFLICT (event_id, team_id) DO UPDATE SET
    payment_status = 'paid', registration_status = 'confirmed';

  RETURN jsonb_build_object('success', true, 'event_id', v_order.event_id, 'team_id', v_order.team_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_finalize_strongest_team_event_atomic(p_event_id uuid, p_best_gk_user_id uuid DEFAULT NULL::uuid, p_best_gk_team_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_event    RECORD;
  v_month_key text := public.vsp_cairo_month_key(now());
  v_part     RECORD;
  v_rank     int := 0;
  v_xp       numeric;
BEGIN
  PERFORM public.require_active_admin_actor();

  SELECT * INTO v_event FROM public.strongest_team_events WHERE id = p_event_id FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success', false, 'error', 'EVENT_NOT_FOUND'); END IF;
  IF v_event.xp_distributed THEN RETURN jsonb_build_object('success', true, 'already_finalized', true); END IF;

  -- Compute weighted totals per participating team
  UPDATE public.strongest_team_participants p
  SET total_weighted_score = COALESCE((
    SELECT SUM(sc.weighted_points)
    FROM public.strongest_team_scores sc
    WHERE sc.event_id = p_event_id AND sc.team_id = p.team_id
  ), 0)
  WHERE p.event_id = p_event_id AND p.registration_status = 'confirmed';

  FOR v_part IN
    SELECT * FROM public.strongest_team_participants
    WHERE event_id = p_event_id AND registration_status = 'confirmed'
    ORDER BY total_weighted_score DESC, registered_at ASC
  LOOP
    v_rank := v_rank + 1;
    v_xp := CASE v_rank WHEN 1 THEN 1400.0 WHEN 2 THEN 1100.0 WHEN 3 THEN 800.0 WHEN 4 THEN 600.0 ELSE 0.0 END;

    UPDATE public.strongest_team_participants
    SET final_rank = v_rank, xp_awarded = v_xp
    WHERE id = v_part.id;

    IF v_xp > 0 THEN
    INSERT INTO public.team_xp_ledger (
      season_id, team_id, source_type, source_ref_id, idempotency_key,
      xp_delta, month_key, reason, metadata, created_by
    ) VALUES (
      v_event.season_id, v_part.team_id, 'strongest_team', p_event_id::text,
      'strongest:' || p_event_id::text || ':team:' || v_part.team_id::text,
      v_xp, v_month_key, 'نتيجة بطولة أقوى فريق (المركز ' || v_rank || ')',
      jsonb_build_object('event_id', p_event_id, 'rank', v_rank, 'score', v_part.total_weighted_score),
      auth.uid()
    ) ON CONFLICT (idempotency_key) DO NOTHING;
    END IF;

    UPDATE public.team_season_progress
    SET strongest_team_participations = strongest_team_participations + 1,
        strongest_team_wins = strongest_team_wins + CASE WHEN v_rank = 1 THEN 1 ELSE 0 END,
        updated_at = now()
    WHERE season_id = v_event.season_id AND team_id = v_part.team_id;

    IF v_rank = 1 THEN
      PERFORM public.vsp_unlock_achievement_if_new(
        v_event.season_id, v_part.team_id, 'strongest_team_winner',
        'أقوى فريق', 'Strongest Team',
        'التتويج بلقب بطولة أقوى فريق الرسمية من VSP.',
        'Won the official VSP Strongest Team Championship.',
        'strongest_team', p_event_id::text
      );
    END IF;

    PERFORM public.vsp_grant_tournament_mission_if_eligible(v_event.season_id, v_month_key, v_part.team_id, 'strongest:' || p_event_id::text);
    PERFORM public.vsp_refresh_team_season_state(v_event.season_id, v_part.team_id);
  END LOOP;

  UPDATE public.strongest_team_events
  SET status = 'completed',
      rules_locked = true,
      xp_distributed = true,
      best_gk_winner_user_id = COALESCE(p_best_gk_user_id, best_gk_winner_user_id),
      best_gk_winner_team_id = COALESCE(p_best_gk_team_id, best_gk_winner_team_id),
      updated_at = now()
  WHERE id = p_event_id;

  INSERT INTO public.system_audit_logs (action, table_name, record_id, new_data, changed_by, changed_by_role, created_at)
  VALUES ('finalize_strongest_team', 'strongest_team_events', p_event_id,
          jsonb_build_object('best_gk_user_id', p_best_gk_user_id, 'teams_finalized', v_rank), auth.uid(), 'admin', now());

  RETURN jsonb_build_object('success', true, 'teams_finalized', v_rank);
END;
$function$;

COMMIT;
