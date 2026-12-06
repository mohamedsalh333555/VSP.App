-- Review only, after strongest capacity and paid reservations.
BEGIN;
-- Take the same event row lock when scores are inserted, revised or removed.
-- Normal venue deletion can cascade scores when the parent row no longer exists.
CREATE FUNCTION public.guard_strongest_team_score_event()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path TO 'pg_catalog','public','pg_temp' AS $guard$
DECLARE
  v_id uuid;
  v_finalized boolean;
BEGIN
  IF TG_OP='UPDATE' AND (NEW.event_id, NEW.test_id, NEW.team_id) IS DISTINCT FROM (OLD.event_id, OLD.test_id, OLD.team_id) THEN
    RAISE EXCEPTION 'SCORE_IDENTITY_IMMUTABLE' USING ERRCODE='23514';
  END IF;
  IF TG_OP='DELETE' THEN v_id:=OLD.event_id; ELSE v_id:=NEW.event_id; END IF;
  SELECT xp_distributed INTO v_finalized FROM public.strongest_team_events WHERE id=v_id FOR UPDATE;
  IF v_finalized IS TRUE THEN
    RAISE EXCEPTION 'STRONGEST_TEAM_RESULTS_ALREADY_FINALIZED' USING ERRCODE='23514';
  END IF;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.strongest_team_tests t WHERE t.id=NEW.test_id AND t.event_id=v_id) THEN
    RAISE EXCEPTION 'STRONGEST_TEAM_SCORE_TEST_EVENT_MISMATCH' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION public.guard_strongest_team_score_event() FROM PUBLIC;
CREATE TRIGGER strongest_team_score_finalization_guard
BEFORE INSERT OR UPDATE OR DELETE ON public.strongest_team_scores
FOR EACH ROW EXECUTE FUNCTION public.guard_strongest_team_score_event();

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

  IF v_event.status <> 'ongoing' THEN RETURN jsonb_build_object('success',false,'error','NOT_ONGOING'); END IF;
  IF (SELECT count(*) FROM public.strongest_team_tests st WHERE st.event_id = p_event_id) <> 5 THEN
    RETURN jsonb_build_object('success',false,'error','INCOMPLETE_TESTS');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.strongest_team_participants p WHERE p.event_id=p_event_id AND p.registration_status='confirmed') THEN
    RETURN jsonb_build_object('success',false,'error','NO_CONFIRMED_TEAMS');
  END IF;
  IF EXISTS (SELECT 1 FROM public.strongest_paid_seat_reservations h
    WHERE h.event_id=p_event_id AND h.state IN ('held','dispatch_unknown','provider_pending','needs_review')) THEN
    RETURN jsonb_build_object('success',false,'error','PAYMENT_RECONCILIATION_REQUIRED');
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.strongest_team_participants p
    CROSS JOIN public.strongest_team_tests t
    WHERE p.event_id=p_event_id AND p.registration_status='confirmed' AND t.event_id=p_event_id
      AND NOT EXISTS (SELECT 1 FROM public.strongest_team_scores sc WHERE sc.event_id=p_event_id AND sc.team_id=p.team_id AND sc.test_id=t.id AND sc.approved_at IS NOT NULL)
  ) THEN
    RETURN jsonb_build_object('success',false,'error','INCOMPLETE_APPROVED_SCORES');
  END IF;
  IF (p_best_gk_user_id IS NOT NULL OR p_best_gk_team_id IS NOT NULL) AND NOT EXISTS (
    SELECT 1 FROM public.strongest_team_participants p WHERE p.event_id=p_event_id
      AND p.registration_status='confirmed' AND p.team_id=p_best_gk_team_id AND p.goalkeeper_user_id=p_best_gk_user_id
  ) THEN
    RETURN jsonb_build_object('success',false,'error','INVALID_BEST_GOALKEEPER');
  END IF;

  -- Compute weighted totals per participating team
  UPDATE public.strongest_team_participants p
  SET total_weighted_score = COALESCE((
    SELECT SUM(sc.weighted_points)
    FROM public.strongest_team_scores sc
    WHERE sc.event_id = p_event_id AND sc.team_id = p.team_id AND sc.approved_at IS NOT NULL
      AND EXISTS (SELECT 1 FROM public.strongest_team_tests st WHERE st.id=sc.test_id AND st.event_id=p_event_id)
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
