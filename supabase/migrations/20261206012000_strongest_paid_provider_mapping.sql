-- Stacked after the closed-by-default reservation migration. Required before
-- the draft Edge webhook can inspect signed provider-order routing.
BEGIN;
CREATE FUNCTION public.resolve_strongest_paid_callback(
  p_provider_order text, p_reference_hint text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'public','pg_temp' AS $$
DECLARE
  v_ref text;
  v_count integer;
BEGIN
  -- This provider order id is an HMAC-covered field; the hint is never
  -- authoritative and is not returned as a settlement reference.
  IF p_provider_order IS NULL OR p_provider_order !~ '^[0-9]+$' THEN
    RETURN jsonb_build_object('kind','none');
  END IF;
  SELECT o.order_reference INTO v_ref
    FROM public.strongest_paid_seat_reservations h
    JOIN public.strongest_team_orders o ON o.id=h.order_id
    WHERE h.provider_order_id=p_provider_order;
  IF FOUND THEN RETURN jsonb_build_object('kind','reservation','reference',v_ref); END IF;

  SELECT count(*)::integer,min(o.order_reference) INTO v_count,v_ref
    FROM public.strongest_team_orders o
    WHERE o.paymob_order_id=p_provider_order
      AND NOT EXISTS (SELECT 1 FROM public.strongest_paid_seat_reservations h WHERE h.order_id=o.id);
  IF v_count>1 THEN RETURN jsonb_build_object('kind','legacy_unbound'); END IF;
  IF v_count=1 THEN RETURN jsonb_build_object('kind','legacy','reference',v_ref); END IF;
  IF p_reference_hint IS NOT NULL THEN
    IF EXISTS (SELECT 1 FROM public.strongest_team_orders o
       JOIN public.strongest_paid_seat_reservations h ON h.order_id=o.id WHERE o.order_reference=p_reference_hint) THEN
      RETURN jsonb_build_object('kind','reservation_unbound');
    END IF;
    IF EXISTS (SELECT 1 FROM public.strongest_team_orders o WHERE o.order_reference=p_reference_hint) THEN
      RETURN jsonb_build_object('kind','legacy_unbound');
    END IF;
  END IF;
  RETURN jsonb_build_object('kind','none');
END;
$$;
REVOKE ALL ON FUNCTION public.resolve_strongest_paid_callback(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.resolve_strongest_paid_callback(text,text) TO service_role;
COMMIT;
