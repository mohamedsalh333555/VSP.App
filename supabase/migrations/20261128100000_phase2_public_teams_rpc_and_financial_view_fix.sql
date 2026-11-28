-- Phase 02 / Phase 07 Remediation:
-- 1. Fix v_financial_reconciliation JSON key extraction mismatch against get_owner_financial_summary()
-- 2. Add narrow, non-PII public teams RPCs for Website (/teams) without granting anon broad SELECT on public.teams
-- 3. Resolve Edge Function base URL from internal_function_secrets('functions_base_url') so Staging triggers never call Production

-- ============================================================================
-- 1. Fix public.v_financial_reconciliation key names
-- ============================================================================
CREATE OR REPLACE VIEW public.v_financial_reconciliation
WITH (security_invoker = true) AS
SELECT
  u.id AS owner_id,
  u.name AS owner_name,
  u.phone AS owner_phone,
  (
    SELECT count(*) AS count
    FROM public.bookings b
    WHERE b.owner_id = u.id
      AND b.status <> 'cancelled'::text
  ) AS active_bookings_count,
  COALESCE((fs.fs ->> 'online_collected_revenue')::numeric, 0) AS total_online_revenue,
  COALESCE((fs.fs ->> 'realized_online_revenue')::numeric, 0) AS completed_online_revenue,
  COALESCE((fs.fs ->> 'upcoming_online_revenue')::numeric, 0) AS escrow_online_revenue,
  COALESCE((fs.fs ->> 'total_gateway_fees')::numeric, 0) AS total_gateway_fees,
  COALESCE((fs.fs ->> 'total_platform_fees')::numeric, 0) AS total_platform_commission,
  COALESCE((fs.fs ->> 'cash_revenue')::numeric, 0) AS total_pitch_cash_revenue,
  COALESCE((fs.fs ->> 'accumulated_cash_debt')::numeric, 0) AS accumulated_cash_debt,
  COALESCE((fs.fs ->> 'debt_limit')::numeric, 0) AS debt_limit,
  COALESCE((fs.fs ->> 'is_debt_blocked')::boolean, false) AS is_debt_blocked,
  COALESCE((fs.fs ->> 'total_withdrawn')::numeric, 0) AS total_withdrawn,
  COALESCE((fs.fs ->> 'pending_payouts')::numeric, 0) AS pending_payouts,
  COALESCE((fs.fs ->> 'available_balance')::numeric, 0) AS available_balance
FROM public.users u
CROSS JOIN LATERAL public.get_owner_financial_summary(u.id) fs(fs)
WHERE u.role = ANY (ARRAY['owner'::text, 'admin'::text, 'co_founder'::text, 'cofounder'::text, 'super_admin'::text]);

REVOKE ALL ON public.v_financial_reconciliation FROM PUBLIC, anon;
GRANT SELECT ON public.v_financial_reconciliation TO authenticated, service_role;

-- ============================================================================
-- 2. Narrow non-PII public teams RPCs (replaces anon view access cleanly)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_public_teams_directory(p_limit integer DEFAULT 100)
RETURNS TABLE (
  id uuid,
  name text,
  logo_url text,
  governorate text,
  sport_type text,
  matches_played integer,
  wins integer,
  draws integer,
  losses integer,
  championships_won integer,
  bio text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT
    t.id,
    t.name,
    t.logo_url,
    t.governorate,
    t.sport_type,
    COALESCE(t.matches_played, 0)::integer AS matches_played,
    COALESCE(t.wins, 0)::integer AS wins,
    COALESCE(t.draws, 0)::integer AS draws,
    COALESCE(t.losses, 0)::integer AS losses,
    COALESCE(t.championships_won, 0)::integer AS championships_won,
    t.bio
  FROM public.teams t
  ORDER BY COALESCE(t.wins, 0) DESC, t.created_at DESC
  LIMIT GREATEST(1, LEAST(COALESCE(p_limit, 100), 200));
$$;

REVOKE ALL ON FUNCTION public.get_public_teams_directory(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_public_teams_directory(integer) TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.get_public_team_detail(p_team_id uuid)
RETURNS TABLE (
  id uuid,
  name text,
  logo_url text,
  governorate text,
  sport_type text,
  matches_played integer,
  wins integer,
  draws integer,
  losses integer,
  championships_won integer,
  bio text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT
    t.id,
    t.name,
    t.logo_url,
    t.governorate,
    t.sport_type,
    COALESCE(t.matches_played, 0)::integer AS matches_played,
    COALESCE(t.wins, 0)::integer AS wins,
    COALESCE(t.draws, 0)::integer AS draws,
    COALESCE(t.losses, 0)::integer AS losses,
    COALESCE(t.championships_won, 0)::integer AS championships_won,
    t.bio
  FROM public.teams t
  WHERE t.id = p_team_id
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public.get_public_team_detail(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_public_team_detail(uuid) TO anon, authenticated, service_role;

-- ============================================================================
-- 3. Environment-aware trigger URL lookup (prevents Staging -> Prod crosstalk)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.handle_new_notification_fcm()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_base_url text;
  v_url text;
  v_secret text;
BEGIN
  SELECT NULLIF(trim(s.secret), '') INTO v_base_url
  FROM public.internal_function_secrets AS s
  WHERE s.name = 'functions_base_url'
  LIMIT 1;

  v_url := COALESCE(v_base_url, 'https://mktqkddbcddrxjxabdua.supabase.co/functions/v1') || '/fcm_push';

  SELECT s.secret INTO v_secret
  FROM public.internal_function_secrets AS s
  WHERE s.name = 'fcm_push'
  LIMIT 1;

  IF v_secret IS NULL OR length(v_secret) < 32 THEN
    RAISE WARNING 'FCM push trigger skipped: internal secret is missing or too short';
    RETURN NEW;
  END IF;

  PERFORM net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_secret
    ),
    body := jsonb_build_object('record', row_to_json(NEW))
  );
  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'FCM push trigger exception (safe-bypass): %', SQLERRM;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.trigger_cancellation_refund_worker()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_base_url text;
  v_url text;
  v_secret text;
BEGIN
  SELECT NULLIF(trim(s.secret), '') INTO v_base_url
  FROM public.internal_function_secrets AS s
  WHERE s.name = 'functions_base_url'
  LIMIT 1;

  v_url := COALESCE(v_base_url, 'https://mktqkddbcddrxjxabdua.supabase.co/functions/v1') || '/process_tournament_refund';

  SELECT secret INTO v_secret
  FROM public.internal_function_secrets
  WHERE name = 'refund_worker'
  LIMIT 1;

  IF COALESCE(v_secret, '') = '' THEN
    RAISE WARNING 'Dedicated refund_worker secret is missing; refund worker push skipped safely. Cron will reconcile.';
    RETURN NEW;
  END IF;

  PERFORM net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_secret
    ),
    body := jsonb_build_object('action', 'process_queue')
  );

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'Refund worker trigger exception (safe-bypass): %', SQLERRM;
  RETURN NEW;
END;
$function$;
