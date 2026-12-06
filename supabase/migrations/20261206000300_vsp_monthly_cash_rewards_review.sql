-- Review-only monthly cash award model. No production configuration is seeded.
-- This schema creates neither payable entitlements nor money movement.
CREATE SCHEMA vsp_monthly_reward_review;

REVOKE ALL ON SCHEMA vsp_monthly_reward_review FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE vsp_monthly_reward_review.review_periods (
  month_key text NOT NULL CHECK (month_key ~ '^[1-9][0-9]{3}-(0[1-9]|1[0-2])$'),
  governorate_key text NOT NULL CHECK (governorate_key <> '' AND governorate_key = lower(btrim(governorate_key))),
  season_id uuid NOT NULL,
  budget_cap_egp integer NOT NULL CHECK (budget_cap_egp BETWEEN 0 AND 1450),
  review_enabled boolean NOT NULL DEFAULT false,
  PRIMARY KEY (month_key, governorate_key),
  UNIQUE (month_key) -- One funded cohort per month until expansion is explicitly approved.
);

CREATE TABLE vsp_monthly_reward_review.frozen_snapshots (
  month_key text NOT NULL,
  governorate_key text NOT NULL,
  season_id uuid NOT NULL,
  policy_code text NOT NULL DEFAULT 'monthly_cash_top_ten_v1' CHECK (policy_code = 'monthly_cash_top_ten_v1'),
  sport_type text NOT NULL DEFAULT 'football' CHECK (sport_type = 'football'),
  cash_total_egp integer NOT NULL CHECK (cash_total_egp = 1450),
  rows jsonb NOT NULL CHECK (jsonb_typeof(rows) = 'array' AND jsonb_array_length(rows) = 10),
  frozen_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (month_key, governorate_key),
  FOREIGN KEY (month_key, governorate_key)
    REFERENCES vsp_monthly_reward_review.review_periods (month_key, governorate_key)
);

ALTER TABLE vsp_monthly_reward_review.review_periods ENABLE ROW LEVEL SECURITY;
ALTER TABLE vsp_monthly_reward_review.frozen_snapshots ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON ALL TABLES IN SCHEMA vsp_monthly_reward_review FROM PUBLIC, anon, authenticated, service_role;

-- Callable only by the database owner from a reviewed SQL session. Intentionally not an API RPC.
CREATE FUNCTION vsp_monthly_reward_review.freeze_snapshot(
  p_month text,
  p_governorate text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = pg_catalog
AS $$
DECLARE
  v_gov text := lower(btrim(p_governorate));
  v_start date;
  v_end date;
  v_period vsp_monthly_reward_review.review_periods%ROWTYPE;
  v_snapshot vsp_monthly_reward_review.frozen_snapshots%ROWTYPE;
  v_rows jsonb;
  v_count integer;
  v_teams integer;
  v_contiguous boolean;
  v_requires_tie boolean;
  v_total integer;
BEGIN
  IF p_month IS NULL OR p_month !~ '^[1-9][0-9]{3}-(0[1-9]|1[0-2])$'
    OR v_gov IS NULL OR v_gov = '' THEN
    RETURN jsonb_build_object('success', false, 'error', 'INVALID_MONTHLY_REVIEW_SCOPE');
  END IF;

  SELECT * INTO v_period
  FROM vsp_monthly_reward_review.review_periods rp
  WHERE rp.month_key = p_month AND rp.governorate_key = v_gov
  FOR UPDATE;
  IF NOT FOUND OR NOT v_period.review_enabled THEN
    RETURN jsonb_build_object('success', false, 'error', 'MONTHLY_REVIEW_DISABLED');
  END IF;

  v_start := to_date(p_month || '-01', 'YYYY-MM-DD');
  v_end := (v_start + INTERVAL '1 month')::date;
  IF v_end > (now() AT TIME ZONE 'Africa/Cairo')::date THEN
    RETURN jsonb_build_object('success', false, 'error', 'CAIRO_MONTH_NOT_CLOSED');
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.competition_seasons s
    WHERE s.id = v_period.season_id
      AND s.starts_at < (v_end::timestamp AT TIME ZONE 'Africa/Cairo')
      AND s.ends_at >= (v_start::timestamp AT TIME ZONE 'Africa/Cairo')
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'MONTHLY_REVIEW_SEASON_MISMATCH');
  END IF;

  -- Do not reset, reinterpret or double-count any legacy award for the same month/cohort.
  IF EXISTS (
    SELECT 1 FROM public.monthly_champion_awards a
    WHERE a.month_key = p_month AND lower(btrim(a.governorate)) = v_gov
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'LEGACY_AWARD_OVERLAP');
  END IF;
  IF v_period.budget_cap_egp < 1450 THEN
    RETURN jsonb_build_object('success', false, 'error', 'MONTHLY_REVIEW_BUDGET_INSUFFICIENT');
  END IF;

  SELECT * INTO v_snapshot
  FROM vsp_monthly_reward_review.frozen_snapshots fs
  WHERE fs.month_key = p_month AND fs.governorate_key = v_gov;
  IF FOUND THEN
    IF v_snapshot.season_id <> v_period.season_id THEN
      RETURN jsonb_build_object('success', false, 'error', 'FROZEN_MONTHLY_REVIEW_SCOPE_CHANGED');
    END IF;
    RETURN jsonb_build_object(
      'success', true, 'replayed', true, 'review_only', true,
      'cash_total_egp', v_snapshot.cash_total_egp, 'rows', v_snapshot.rows
    );
  END IF;

  -- Dependency on the independently reviewed canonical ranking helper. No legacy RPC fallback.
  IF to_regprocedure('public.vsp_monthly_league_rows(uuid,text,text,text)') IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'CANONICAL_MONTHLY_STANDINGS_UNAVAILABLE');
  END IF;

  WITH selected AS MATERIALIZED (
    SELECT r.team_id, r.standing_rank, r.needs_tie_review, r.ranking_points,
           r.wins, r.head_to_head_points, r.matches_played
    FROM public.vsp_monthly_league_rows(v_period.season_id, p_month, v_gov, 'football') r
    WHERE r.standing_rank BETWEEN 1 AND 10
  ), projected AS (
    SELECT *, CASE standing_rank
      WHEN 1 THEN 400 WHEN 2 THEN 200 WHEN 3 THEN 150 ELSE 100 END AS cash_egp
    FROM selected
  )
  SELECT count(*)::integer, count(DISTINCT team_id)::integer,
         count(DISTINCT standing_rank) = 10,
         COALESCE(bool_or(needs_tie_review IS DISTINCT FROM FALSE), false), COALESCE(sum(cash_egp), 0)::integer,
         COALESCE(jsonb_agg(jsonb_build_object(
           'team_id', team_id, 'rank', standing_rank, 'cash_egp', cash_egp,
           'ranking_points', ranking_points, 'wins', wins,
           'head_to_head_points', head_to_head_points, 'matches_played', matches_played
         ) ORDER BY standing_rank), '[]'::jsonb)
  INTO v_count, v_teams, v_contiguous, v_requires_tie, v_total, v_rows
  FROM projected;

  IF v_requires_tie THEN
    RETURN jsonb_build_object('success', false, 'error', 'UNRESOLVED_MONTHLY_REWARD_TIE');
  END IF;
  IF v_count < 10 THEN
    RETURN jsonb_build_object('success', false, 'error', 'MONTHLY_REVIEW_FEWER_THAN_TEN_TEAMS');
  END IF;
  IF v_count <> 10 OR v_teams <> 10 OR NOT v_contiguous OR v_total <> 1450 THEN
    RETURN jsonb_build_object('success', false, 'error', 'INVALID_MONTHLY_REVIEW_STANDINGS');
  END IF;

  INSERT INTO vsp_monthly_reward_review.frozen_snapshots
    (month_key, governorate_key, season_id, cash_total_egp, rows)
  VALUES (p_month, v_gov, v_period.season_id, v_total, v_rows);
  RETURN jsonb_build_object(
    'success', true, 'replayed', false, 'review_only', true,
    'cash_total_egp', v_total, 'rows', v_rows
  );
END;
$$;

REVOKE ALL ON FUNCTION vsp_monthly_reward_review.freeze_snapshot(text,text)
  FROM PUBLIC, anon, authenticated, service_role;

COMMENT ON SCHEMA vsp_monthly_reward_review IS
  'Unexposed, disabled-by-default cash reward review; review snapshots are not payable awards.';
