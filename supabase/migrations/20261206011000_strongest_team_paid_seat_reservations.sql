-- REVIEW ONLY. Apply after 20261206010000; keep the Edge checkout gate closed.
BEGIN;
CREATE TABLE public.strongest_paid_checkout_gate (
  singleton boolean PRIMARY KEY DEFAULT true CHECK (singleton),
  enabled boolean NOT NULL DEFAULT false
);
INSERT INTO public.strongest_paid_checkout_gate (enabled) VALUES (false);
CREATE TABLE public.strongest_paid_seat_reservations (
  order_id uuid PRIMARY KEY REFERENCES public.strongest_team_orders(id),
  event_id uuid NOT NULL REFERENCES public.strongest_team_events(id),
  team_id uuid NOT NULL REFERENCES public.teams(id),
  state text NOT NULL DEFAULT 'held' CHECK
    (state IN ('held','dispatch_unknown','provider_pending','needs_review','confirmed','abandoned_unsent')),
  gross_cents int CHECK (gross_cents > 0),
  provider_order_id text UNIQUE,
  captured_txn_id text UNIQUE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (state IN ('held','abandoned_unsent') OR gross_cents IS NOT NULL),
  CHECK (state NOT IN ('provider_pending','confirmed') OR provider_order_id IS NOT NULL),
  CHECK (state <> 'confirmed' OR captured_txn_id IS NOT NULL)
);
CREATE UNIQUE INDEX strongest_paid_seat_one_active_per_team
  ON public.strongest_paid_seat_reservations (event_id,team_id)
  WHERE state IN ('held','dispatch_unknown','provider_pending','needs_review');
CREATE INDEX strongest_paid_seat_event
  ON public.strongest_paid_seat_reservations (event_id,state);
CREATE TABLE public.strongest_payment_reconciliation (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_reference text NOT NULL,
  provider_order_id text NOT NULL DEFAULT '',
  provider_txn_id text NOT NULL DEFAULT '',
  gross_cents int,
  reason text NOT NULL,
  first_seen_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(order_reference, provider_order_id, provider_txn_id, reason)
);
ALTER TABLE public.strongest_paid_checkout_gate ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.strongest_paid_seat_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.strongest_payment_reconciliation ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.strongest_paid_checkout_gate, public.strongest_paid_seat_reservations,
  public.strongest_payment_reconciliation FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON public.strongest_paid_seat_reservations, public.strongest_payment_reconciliation TO service_role;

-- No PII/order identifiers from this helper leave the server. Every caller holds
-- the event row lock when making an inventory decision.
CREATE FUNCTION public.strongest_team_seats_in_use(p_event_id uuid) RETURNS integer
LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path TO 'public','pg_temp' AS $$
  SELECT ((SELECT count(*) FROM public.strongest_team_participants
    WHERE event_id=p_event_id AND registration_status='confirmed') +
    (SELECT count(*) FROM public.strongest_paid_seat_reservations
     WHERE event_id=p_event_id AND state IN ('held','dispatch_unknown','provider_pending','needs_review')))::int;
$$;
REVOKE ALL ON FUNCTION public.strongest_team_seats_in_use(uuid) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION public.validate_strongest_team_capacity_update()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public','pg_temp' AS $$
BEGIN
  IF NEW.max_teams IS DISTINCT FROM OLD.max_teams
     AND NEW.max_teams < public.strongest_team_seats_in_use(OLD.id) THEN
    RAISE EXCEPTION 'STRONGEST_TEAM_CAPACITY_BELOW_OCCUPIED' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$$;

-- Each operation locks the event first. Dispatch claim commits before any
-- provider call. Exactly one claim may authorize transport; errors/timeouts
-- must never re-arm it. This SQL has no provider access itself.
CREATE FUNCTION public.transition_strongest_paid_seat(
  p_reference text, p_action text, p_captain uuid DEFAULT NULL,
  p_gross_cents int DEFAULT NULL, p_provider_order text DEFAULT NULL, p_txn text DEFAULT NULL
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public','pg_temp' AS $$
DECLARE
  o public.strongest_team_orders%ROWTYPE;
  h public.strongest_paid_seat_reservations%ROWTYPE;
  ev public.strongest_team_events%ROWTYPE;
  provider_order text := nullif(btrim(p_provider_order),'');
  txn text := nullif(btrim(p_txn),'');
  v_reason text;
BEGIN
  SELECT * INTO o FROM public.strongest_team_orders WHERE order_reference=p_reference;
  IF NOT FOUND THEN RETURN jsonb_build_object('success',false,'error','ORDER_NOT_FOUND'); END IF;
  SELECT * INTO ev FROM public.strongest_team_events WHERE id=o.event_id FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success',false,'error','EVENT_NOT_FOUND'); END IF;
  SELECT * INTO o FROM public.strongest_team_orders WHERE id=o.id FOR UPDATE;
  SELECT * INTO h FROM public.strongest_paid_seat_reservations WHERE order_id=o.id FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success',false,'error','SEAT_RESERVATION_NOT_FOUND'); END IF;

  IF p_action='claim_dispatch' THEN
    IF NOT EXISTS (SELECT 1 FROM public.strongest_paid_checkout_gate WHERE enabled)
       OR o.captain_user_id IS DISTINCT FROM p_captain OR ev.status <> 'registration_open'
       OR p_gross_cents IS NULL OR p_gross_cents < o.amount*100 THEN
      RETURN jsonb_build_object('success',false,'error','DISPATCH_NOT_ALLOWED');
    END IF;
    IF h.state <> 'held' THEN
      RETURN jsonb_build_object('success',false,'error','DISPATCH_ALREADY_CLAIMED','state',h.state);
    END IF;
    UPDATE public.strongest_paid_seat_reservations SET state='dispatch_unknown',
      gross_cents=p_gross_cents,updated_at=now() WHERE order_id=o.id;
    RETURN jsonb_build_object('success',true,'dispatch',true,'reference',o.order_reference);
  ELSIF p_action='abandon_unsent' THEN
    IF h.state <> 'held' THEN
      RETURN jsonb_build_object('success',false,'error','PROVIDER_STATUS_UNRESOLVED','state',h.state);
    END IF;
    UPDATE public.strongest_paid_seat_reservations SET state='abandoned_unsent',updated_at=now() WHERE order_id=o.id;
    UPDATE public.strongest_team_orders SET payment_status='failed',updated_at=now() WHERE id=o.id;
    RETURN jsonb_build_object('success',true,'state','abandoned_unsent');
  ELSIF p_action='associate_provider' THEN
    IF provider_order IS NOT NULL AND h.provider_order_id=provider_order
       AND h.state IN ('provider_pending','confirmed') THEN
      RETURN jsonb_build_object('success',true,'state',h.state,'replayed',true);
    END IF;
    IF provider_order IS NOT NULL AND h.state IN ('dispatch_unknown','needs_review') AND h.provider_order_id IS NULL THEN
      BEGIN
        UPDATE public.strongest_paid_seat_reservations SET state='provider_pending',
          provider_order_id=provider_order,updated_at=now() WHERE order_id=o.id;
        UPDATE public.strongest_team_orders SET paymob_order_id=provider_order,updated_at=now() WHERE id=o.id;
        RETURN jsonb_build_object('success',true,'state','provider_pending');
      EXCEPTION WHEN unique_violation THEN
        v_reason:='PROVIDER_ORDER_ALREADY_ASSOCIATED';
      END;
    ELSE v_reason:='PROVIDER_ORDER_UNVERIFIED';
    END IF;
  ELSIF p_action='record_uncertain' THEN
    IF h.state NOT IN ('dispatch_unknown','provider_pending','needs_review') THEN
      RETURN jsonb_build_object('success',false,'error','INVALID_REVIEW_STATE');
    END IF;
    v_reason:='PROVIDER_OUTCOME_UNCERTAIN';
  ELSIF p_action='settle_capture' THEN
    IF provider_order IS NULL OR txn IS NULL OR p_gross_cents IS NULL OR p_gross_cents <= 0 THEN
      RETURN jsonb_build_object('success',false,'error','CAPTURE_EVIDENCE_REQUIRED');
    END IF;
    IF h.state='confirmed' AND h.provider_order_id=provider_order
       AND h.captured_txn_id=txn AND h.gross_cents=p_gross_cents THEN
      RETURN jsonb_build_object('success',true,'state','confirmed','replayed',true);
    END IF;
    -- Serialize a provider transaction identity across otherwise unrelated events.
    PERFORM pg_advisory_xact_lock(hashtextextended(txn,7281));
    IF EXISTS (SELECT 1 FROM public.strongest_team_orders WHERE id<>o.id AND paymob_txn_id=txn) THEN
      v_reason:='CAPTURE_TRANSACTION_ALREADY_RECORDED';
    ELSIF h.state NOT IN ('provider_pending','needs_review') OR h.provider_order_id IS DISTINCT FROM provider_order
       OR h.gross_cents IS DISTINCT FROM p_gross_cents THEN
      v_reason:='CAPTURE_NOT_MATCHED_TO_HELD_ATTEMPT';
    ELSIF ev.status NOT IN ('registration_open','registration_closed')
       OR public.strongest_team_seats_in_use(o.event_id)>ev.max_teams
       OR EXISTS (SELECT 1 FROM public.strongest_team_participants
                  WHERE event_id=o.event_id AND team_id=o.team_id) THEN
      v_reason:='CAPTURE_REQUIRES_NO_SEAT_RECONCILIATION';
    ELSE
      BEGIN
        UPDATE public.strongest_paid_seat_reservations SET state='confirmed',
          captured_txn_id=txn,updated_at=now() WHERE order_id=o.id;
        UPDATE public.strongest_team_orders SET payment_status='paid',paymob_txn_id=txn,updated_at=now() WHERE id=o.id;
        INSERT INTO public.strongest_team_participants(event_id,team_id,captain_id,
          selected_player_ids,goalkeeper_user_id,fee_snapshot_egp,payment_status,registration_status)
          VALUES (o.event_id,o.team_id,o.captain_user_id,o.selected_player_ids,
            o.goalkeeper_user_id,o.amount,'paid','confirmed');
        RETURN jsonb_build_object('success',true,'state','confirmed');
      EXCEPTION WHEN unique_violation THEN
        v_reason:='CAPTURE_TRANSACTION_OR_TEAM_CONFLICT';
      END;
    END IF;
  ELSE
    RETURN jsonb_build_object('success',false,'error','INVALID_TRANSITION');
  END IF;

  INSERT INTO public.strongest_payment_reconciliation(order_reference,provider_order_id,
    provider_txn_id,gross_cents,reason)
    VALUES (p_reference,coalesce(provider_order,''),coalesce(txn,''),p_gross_cents,v_reason)
    ON CONFLICT DO NOTHING;
  UPDATE public.strongest_paid_seat_reservations SET state='needs_review',updated_at=now()
    WHERE order_id=o.id AND state IN ('dispatch_unknown','provider_pending','needs_review');
  RETURN jsonb_build_object('success',false,'error',v_reason,'reconciliation_required',true);
END;
$$;
REVOKE ALL ON FUNCTION public.transition_strongest_paid_seat(text,text,uuid,int,text,text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.transition_strongest_paid_seat(text,text,uuid,int,text,text)
  TO service_role;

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
  v_existing public.strongest_team_orders%ROWTYPE;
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

  IF COALESCE(v_event.entry_fee_egp, 0) > 0 THEN
    IF NOT EXISTS (SELECT 1 FROM public.strongest_paid_checkout_gate WHERE enabled) THEN
      RETURN jsonb_build_object('success',false,'error','STRONGEST_TEAM_PAID_CHECKOUT_UNAVAILABLE');
    END IF;
    SELECT o.* INTO v_existing FROM public.strongest_team_orders o
      JOIN public.strongest_paid_seat_reservations h ON h.order_id=o.id
      WHERE h.event_id=p_event_id AND h.team_id=p_team_id
        AND h.state IN ('held','dispatch_unknown','provider_pending','needs_review');
    IF FOUND THEN
      IF v_existing.captain_user_id IS DISTINCT FROM v_caller
         OR v_existing.selected_player_ids IS DISTINCT FROM p_selected_player_ids
         OR v_existing.goalkeeper_user_id IS DISTINCT FROM p_goalkeeper_user_id THEN
        RETURN jsonb_build_object('success',false,'error','EXISTING_RESERVATION_CONFLICT');
      END IF;
      RETURN jsonb_build_object('success',true,'requires_payment',true,
        'order_reference',v_existing.order_reference,'order_id',v_existing.id,'amount',v_existing.amount,'replayed',true);
    END IF;
  END IF;

  v_cnt := public.strongest_team_seats_in_use(p_event_id);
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
    INSERT INTO public.strongest_paid_seat_reservations(order_id,event_id,team_id)
      VALUES (v_order_id,p_event_id,p_team_id);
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
  v_event_status text;
BEGIN
  SELECT * INTO v_order FROM public.strongest_team_orders WHERE order_reference = p_order_reference;
  IF NOT FOUND THEN RETURN jsonb_build_object('success', false, 'error', 'ORDER_NOT_FOUND'); END IF;
  SELECT max_teams,status INTO v_max_teams,v_event_status FROM public.strongest_team_events WHERE id = v_order.event_id FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success', false, 'error', 'EVENT_NOT_FOUND'); END IF;
  SELECT * INTO v_order FROM public.strongest_team_orders WHERE id = v_order.id FOR UPDATE;
  IF EXISTS (SELECT 1 FROM public.strongest_paid_seat_reservations WHERE order_id=v_order.id) THEN
    -- Legacy callback has no signed gross parameter. Do not let it convert a new hold.
    INSERT INTO public.strongest_payment_reconciliation(order_reference,provider_order_id,provider_txn_id,reason)
       VALUES (p_order_reference,coalesce(p_paymob_order_id,''),coalesce(p_paymob_txn_id,''),'NEW_RESERVATION_ON_LEGACY_CALLBACK')
       ON CONFLICT DO NOTHING;
    RETURN jsonb_build_object('success',false,'error','NEW_RESERVATION_REQUIRES_VERIFIED_CALLBACK');
  END IF;
  IF v_order.payment_status = 'paid' THEN
    IF v_order.paymob_txn_id IS NOT DISTINCT FROM p_paymob_txn_id THEN
      RETURN jsonb_build_object('success', true, 'already_paid', true);
    END IF;
    INSERT INTO public.strongest_payment_reconciliation(order_reference,provider_order_id,provider_txn_id,reason)
      VALUES(p_order_reference,coalesce(p_paymob_order_id,''),coalesce(p_paymob_txn_id,''),'LEGACY_CAPTURE_TRANSACTION_CONFLICT')
      ON CONFLICT DO NOTHING;
    RETURN jsonb_build_object('success',false,'error','LEGACY_CAPTURE_TRANSACTION_CONFLICT');
  END IF;
  IF nullif(btrim(p_paymob_txn_id),'') IS NULL THEN
    RETURN jsonb_build_object('success',false,'error','CAPTURE_EVIDENCE_REQUIRED');
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(btrim(p_paymob_txn_id),7281));
  IF EXISTS (SELECT 1 FROM public.strongest_team_orders
      WHERE id<>v_order.id AND paymob_txn_id=btrim(p_paymob_txn_id)) THEN
    INSERT INTO public.strongest_payment_reconciliation(order_reference,provider_order_id,provider_txn_id,reason)
      VALUES(p_order_reference,coalesce(p_paymob_order_id,''),btrim(p_paymob_txn_id),'CAPTURE_TRANSACTION_ALREADY_RECORDED')
      ON CONFLICT DO NOTHING;
    RETURN jsonb_build_object('success',false,'error','CAPTURE_TRANSACTION_ALREADY_RECORDED');
  END IF;
  v_cnt := public.strongest_team_seats_in_use(v_order.event_id);
  IF v_cnt >= v_max_teams OR v_event_status NOT IN ('registration_open','registration_closed')
  OR EXISTS (SELECT 1 FROM public.strongest_team_participants
    WHERE event_id=v_order.event_id AND team_id=v_order.team_id)
  OR EXISTS (
    SELECT 1 FROM public.strongest_paid_seat_reservations WHERE event_id=v_order.event_id
      AND team_id=v_order.team_id AND state IN ('held','dispatch_unknown','provider_pending','needs_review')
  ) THEN
    INSERT INTO public.strongest_payment_reconciliation(order_reference,provider_order_id,provider_txn_id,reason)
      VALUES(p_order_reference,coalesce(p_paymob_order_id,''),coalesce(p_paymob_txn_id,''),'LEGACY_CAPTURE_NO_SEAT')
      ON CONFLICT DO NOTHING;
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

REVOKE ALL ON FUNCTION public.confirm_strongest_team_payment_atomic(text,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.confirm_strongest_team_payment_atomic(text,text,text) TO service_role;
COMMIT;
