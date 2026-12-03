-- Monthly league: confirmed participation, not registration or a positive score.
CREATE OR REPLACE FUNCTION public.vsp_monthly_league_rows(
  p_season uuid, p_month text, p_governorate text, p_sport text
)
RETURNS TABLE (
  team_id uuid, team_name text, logo_url text, governorate text, sport_type text,
  ranking_points int, wins int, draws int, losses int, matches_played int,
  current_shield text, head_to_head_points int, standing_rank int,
  position_order int, needs_tie_review boolean
)
LANGUAGE sql STABLE
SET search_path TO 'pg_catalog', 'public', 'pg_temp'
AS $$
  WITH entrants AS MATERIALIZED (
    SELECT r.team_id, t.name::text AS team_name, COALESCE(t.logo_url, '')::text AS logo_url,
           r.governorate::text, r.sport_type::text, r.ranking_points, r.wins,
           r.draws, r.losses, r.matches_played,
           COALESCE(sp.current_shield, 'none')::text AS current_shield,
           lower(btrim(r.governorate)) AS gov_key
    FROM public.team_monthly_rankings r
    JOIN public.teams t ON t.id = r.team_id
    LEFT JOIN public.team_season_progress sp ON sp.team_id = r.team_id AND sp.season_id = r.season_id
    WHERE r.season_id = p_season AND r.month_key = p_month AND r.matches_played > 0
      AND (NULLIF(btrim(p_governorate), '') IS NULL OR lower(btrim(r.governorate)) = lower(btrim(p_governorate)))
      AND (NULLIF(btrim(p_sport), '') IS NULL OR lower(btrim(r.sport_type)) = lower(btrim(p_sport)))
  ),
  group_sizes AS (
    SELECT *, count(*) OVER (PARTITION BY gov_key, ranking_points, wins) AS peer_count
    FROM entrants
  ),
  matches AS (
    SELECT h.team_id AS home_team, a.team_id AS away_team, b.final_outcome
    FROM public.bookings b
    JOIN group_sizes h ON h.team_id = b.player_team_id AND h.peer_count > 1
    JOIN group_sizes a ON a.team_id = b.opponent_team_id
      AND a.gov_key = h.gov_key AND a.ranking_points = h.ranking_points AND a.wins = h.wins
    WHERE b.booking_type = 'challenge' AND b.match_result_status = 'confirmed'
      AND b.final_outcome IN ('homeWin', 'draw', 'awayWin')
      AND b.gamification_processed IS TRUE AND b.player_team_id <> b.opponent_team_id
      AND b.gamification_summary->>'official_season' = 'true'
      AND b.gamification_summary->>'season_id' = p_season::text
      AND b.gamification_summary->>'month_key' = p_month
  ),
  contributions AS (
    SELECT home_team AS team_id, CASE final_outcome WHEN 'homeWin' THEN 3 WHEN 'draw' THEN 1 ELSE 0 END AS points FROM matches
    UNION ALL
    SELECT away_team, CASE final_outcome WHEN 'awayWin' THEN 3 WHEN 'draw' THEN 1 ELSE 0 END FROM matches
  ),
  head_to_head AS (SELECT team_id, SUM(points)::int AS pts FROM contributions GROUP BY team_id),
  scored AS (
    SELECT e.*, COALESCE(h.pts, 0) AS h2h
    FROM entrants e LEFT JOIN head_to_head h USING (team_id)
  )
  SELECT s.team_id, s.team_name, s.logo_url, s.governorate, s.sport_type, s.ranking_points,
         s.wins, s.draws, s.losses, s.matches_played, s.current_shield, s.h2h,
         rank() OVER (
           PARTITION BY s.gov_key
           ORDER BY s.ranking_points DESC, s.wins DESC, s.h2h DESC, s.matches_played ASC
         )::int,
         row_number() OVER (
           PARTITION BY s.gov_key
           ORDER BY s.ranking_points DESC, s.wins DESC, s.h2h DESC, s.matches_played ASC, s.team_id
         )::int,
         count(*) OVER (
           PARTITION BY s.gov_key, s.ranking_points, s.wins, s.h2h, s.matches_played
         ) > 1
  FROM scored s;
$$;

REVOKE ALL ON FUNCTION public.vsp_monthly_league_rows(uuid,text,text,text) FROM PUBLIC, anon, authenticated;

-- Accept the sport before ranking and paginating. Older clients retain the original overload.
CREATE OR REPLACE FUNCTION public.get_monthly_competitive_ranking(
  p_month_key text, p_governorate text, p_sport text, p_limit int, p_offset int
)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public', 'pg_temp'
AS $$
DECLARE
  v_season uuid;
  v_month text := COALESCE(p_month_key, public.vsp_cairo_month_key(now()));
  v_period uuid;
  v_authoritative jsonb;
  v_teams jsonb;
BEGIN
  SELECT id INTO v_season FROM public.vsp_get_active_season();
  IF v_season IS NULL THEN
    RETURN jsonb_build_object('month_key', v_month, 'teams', '[]'::jsonb, 'cash_top_ten', false);
  END IF;

  -- Award projections only from the official matching period, never an app-side hardcoded table.
  IF p_governorate IS NOT NULL
     AND (lower(btrim(p_sport)) = 'football' OR (
       p_sport IS NULL AND NOT EXISTS (
         SELECT 1 FROM public.team_monthly_rankings r
         WHERE r.season_id = v_season AND r.month_key = v_month AND r.matches_played > 0
           AND lower(btrim(r.governorate)) = lower(btrim(p_governorate))
           AND lower(btrim(r.sport_type)) IS DISTINCT FROM 'football'
       )
     )) THEN
    SELECT p.id INTO v_period FROM public.competitive_reward_periods p
    WHERE p.season_id = v_season AND p.month_keys = ARRAY[v_month]
      AND cardinality(p.participating_governorates) = 1
      AND lower(btrim(p.participating_governorates[1])) = lower(btrim(p_governorate))
      AND p.prize_config->>'policy' = 'monthly_cash_top_ten_v1' AND p.is_official_live
      AND p.status IN ('active','under_review','dispute_resolution','finalized','rewards_distribution','completed','archived')
    ORDER BY p.starts_at DESC, p.id LIMIT 1;
  END IF;

  IF v_period IS NOT NULL THEN
    v_authoritative := public.get_canonical_competitive_ranking(
      v_period, p_governorate, ARRAY[v_month], 'Football',
      GREATEST(1, LEAST(COALESCE(p_limit, 50), 100)), GREATEST(0, COALESCE(p_offset, 0))
    );
    SELECT COALESCE(jsonb_agg(
      e.value || jsonb_build_object(
        'rank', COALESCE(e.value->'display_rank', e.value->'rank'),
        'month_key', v_month
      ) ORDER BY e.ord
    ), '[]'::jsonb) INTO v_teams
    FROM jsonb_array_elements(v_authoritative->'teams') WITH ORDINALITY AS e(value, ord);
  ELSE
    SELECT COALESCE(jsonb_agg(
      to_jsonb(q) || jsonb_build_object('rank', q.standing_rank, 'month_key', v_month)
      ORDER BY lower(btrim(q.governorate)), q.position_order
    ), '[]'::jsonb) INTO v_teams
    FROM (
      SELECT * FROM public.vsp_monthly_league_rows(v_season, v_month, p_governorate, p_sport)
      ORDER BY lower(btrim(governorate)), position_order
      LIMIT GREATEST(1, LEAST(COALESCE(p_limit, 50), 100))
      OFFSET GREATEST(0, COALESCE(p_offset, 0))
    ) q;
  END IF;

  RETURN jsonb_build_object(
    'season_id', v_season, 'month_key', v_month, 'teams', v_teams,
    'cash_top_ten', v_period IS NOT NULL,
    'cash_pool_egp', CASE WHEN v_period IS NOT NULL THEN 1450 ELSE NULL END
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_monthly_competitive_ranking(text,text,text,int,int) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_monthly_competitive_ranking(text,text,text,int,int) TO anon, authenticated;

-- The original four-argument endpoint also uses the shared calculation.
CREATE OR REPLACE FUNCTION public.get_monthly_competitive_ranking(
  p_month_key text DEFAULT NULL, p_governorate text DEFAULT NULL,
  p_limit int DEFAULT 50, p_offset int DEFAULT 0
)
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public', 'pg_temp'
AS $$
  SELECT public.get_monthly_competitive_ranking(p_month_key, p_governorate, NULL::text, p_limit, p_offset);
$$;

REVOKE ALL ON FUNCTION public.get_monthly_competitive_ranking(text,text,int,int) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_monthly_competitive_ranking(text,text,int,int) TO anon, authenticated;
