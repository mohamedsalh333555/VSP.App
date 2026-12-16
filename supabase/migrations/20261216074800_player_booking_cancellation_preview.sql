-- Preview only; cancellation, settlement and idempotency remain with the existing writers.
-- Return the same unavailable payload for a missing or unrelated booking.
CREATE OR REPLACE FUNCTION public.preview_player_booking_cancellation(p_booking_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $preview$
DECLARE
  v_actor uuid := auth.uid();
  v_booking record;
  v_now timestamptz := now();
  v_elapsed interval;
  v_grace integer;
  v_cutoff integer;
  v_allowed_until timestamptz;
  v_cash boolean;
  v_source_count bigint;
  v_amount numeric;
  v_paid numeric;
  v_refundable_id boolean;
  v_kind text;
BEGIN
  IF v_actor IS NULL THEN
    RETURN jsonb_build_object('state', 'unavailable');
  END IF;

  SELECT b.status, b.start_time, b.created_at,
         b.payment_method, b.payment_transaction_id,
         b.is_paid, b.deposit_paid, b.payment_status, b.payment_reconcile_state
  INTO v_booking
  FROM public.bookings b
  WHERE b.id = p_booking_id AND (b.created_by_user_id = v_actor OR b.user_id = v_actor);
  IF NOT FOUND THEN
    RETURN jsonb_build_object('state', 'unavailable');
  END IF;

  IF v_booking.status IN ('completed', 'cancelled') THEN
    RETURN jsonb_build_object('state', v_booking.status);
  END IF;
  -- Manual reservations use the separate owner cancellation flow.
  IF strpos(coalesce(v_booking.payment_transaction_id, ''), 'MANUAL') > 0 THEN
    RETURN jsonb_build_object('state', 'owner_managed');
  END IF;

  SELECT player_cancellation_grace_minutes, player_cancellation_cutoff_hours
  INTO v_grace, v_cutoff
  FROM public.platform_business_rules WHERE id = 1;
  IF v_grace IS NULL OR v_cutoff IS NULL
      OR v_booking.start_time IS NULL OR v_booking.created_at IS NULL THEN
    RETURN jsonb_build_object('state', 'unavailable');
  END IF;

  v_elapsed := v_now - v_booking.created_at;
  IF v_booking.start_time <= v_now + make_interval(hours => v_cutoff)
     AND (v_elapsed < interval '0' OR v_elapsed > make_interval(mins => v_grace)) THEN
    RETURN jsonb_build_object('state', 'outside_window');
  END IF;
  v_allowed_until := greatest(
    v_booking.start_time - make_interval(hours => v_cutoff),
    v_booking.created_at + make_interval(mins => v_grace)
  );

  v_cash := lower(coalesce(v_booking.payment_method, '')) = 'cash';
  IF v_cash THEN
    SELECT greatest(coalesce(sum(CASE WHEN t.type = 'refund_cash'
                      THEN -abs(t.amount) ELSE abs(t.amount) END), 0), 0),
           coalesce(sum(abs(t.amount)) FILTER (WHERE t.type <> 'refund_cash'), 0)
    INTO v_amount, v_paid
    FROM public.transactions t
    WHERE t.booking_id = p_booking_id AND t.status = 'completed' AND t.payment_method = 'cash'
      AND t.type IN ('payment', 'deposit', 'cash_settlement', 'cash_collection_adjustment', 'refund_cash');
    IF v_amount = 0 AND (
      v_booking.is_paid IS TRUE OR coalesce(v_booking.deposit_paid, 0) > 0
      OR coalesce(v_booking.payment_status, '') NOT IN ('', 'unpaid', 'failed', 'expired')
    ) THEN
      v_kind := 'review';
      v_amount := NULL;
    ELSE
      v_kind := CASE WHEN v_amount > 0 THEN 'cash_at_venue' ELSE 'none' END;
    END IF;
  ELSE
    -- Mirror the eligible Paymob source predicate; don't estimate an automatic
    -- amount when no matching source or multiple payments need manual review.
    SELECT count(*), max(t.amount), max(coalesce(t.gross_amount, t.amount)),
           bool_or(nullif(regexp_replace(coalesce(t.paymob_transaction_id, t.reference_number),
                     '[^0-9]', '', 'g'), '') IS NOT NULL)
    INTO v_source_count, v_amount, v_paid, v_refundable_id
    FROM public.transactions t
    WHERE t.booking_id = p_booking_id AND t.status = 'completed' AND t.type IN ('payment', 'deposit')
      AND lower(coalesce(t.payment_method, '')) <> 'cash'
      AND (t.paymob_transaction_id IS NOT NULL OR t.reference_number IS NOT NULL);

    IF EXISTS (
      SELECT 1 FROM public.transactions t
      WHERE t.booking_id = p_booking_id AND t.status IN ('pending', 'completed')
        AND t.type IN ('refund', 'refund_card', 'refund_wallet', 'refund_pending')
    ) OR v_source_count > 1
      OR (v_source_count = 1 AND (coalesce(v_amount, 0) <= 0 OR NOT v_refundable_id))
      OR (v_source_count = 0 AND (
        v_booking.is_paid IS TRUE OR coalesce(v_booking.deposit_paid, 0) > 0
        OR coalesce(v_booking.payment_reconcile_state, '') NOT IN ('', 'unpaid', 'failed', 'expired')
        OR coalesce(v_booking.payment_status, '') NOT IN ('', 'unpaid', 'failed', 'expired')
      )) THEN
      v_kind := 'review';
      v_amount := NULL;
    ELSIF v_source_count = 1 THEN
      v_kind := 'gateway_principal';
    ELSE
      -- A recorded gateway payment with no usable identifier needs review too.
      IF EXISTS (
        SELECT 1 FROM public.transactions t
        WHERE t.booking_id = p_booking_id AND t.type IN ('payment', 'deposit')
          AND t.status IN ('pending', 'completed')
          AND lower(coalesce(t.payment_method, '')) <> 'cash'
      ) THEN
        v_kind := 'review';
        v_amount := NULL;
      ELSE
        v_kind := 'none';
        v_amount := 0;
      END IF;
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'state', 'eligible',
    'eligible_until', v_allowed_until,
    -- A wall-clock value, not a new instant; never let phone timezone reinterpret it.
    'deadline_cairo', to_char(timezone('Africa/Cairo', v_allowed_until), 'YYYY-MM-DD"T"HH24:MI:SS'),
    'refund_kind', v_kind,
    'estimated_refund_minor', CASE WHEN v_amount IS NULL THEN NULL ELSE round(v_amount * 100, 0) END,
    'confirmed_paid_minor', CASE WHEN v_amount IS NOT NULL AND v_paid >= v_amount
                                  THEN round(v_paid * 100, 0) END,
    'not_refunded_minor', CASE WHEN v_amount IS NOT NULL AND v_paid >= v_amount
                                THEN round((v_paid - v_amount) * 100, 0) END
  );
END;
$preview$;

REVOKE ALL ON FUNCTION public.preview_player_booking_cancellation(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.preview_player_booking_cancellation(uuid) TO authenticated;
