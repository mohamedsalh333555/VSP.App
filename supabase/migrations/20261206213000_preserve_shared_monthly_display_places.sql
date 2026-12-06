-- Preserve the existing shared display places (1, 1, 2), independently of payouts.
-- Keep canonical head-to-head and fewest-match tie-breakers unchanged.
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
           lower(btrim(r.governorate)) AS gov_key,
           lower(btrim(r.sport_type)) AS sport_key
    FROM public.team_monthly_rankings r
    JOIN public.teams t ON t.id = r.team_id
    LEFT JOIN public.team_season_progress sp ON sp.team_id = r.team_id AND sp.season_id = r.season_id
    WHERE r.season_id = p_season AND r.month_key = p_month AND r.matches_played > 0
      AND (NULLIF(btrim(p_governorate), '') IS NULL OR lower(btrim(r.governorate)) = lower(btrim(p_governorate)))
      AND (NULLIF(btrim(p_sport), '') IS NULL OR lower(btrim(r.sport_type)) = lower(btrim(p_sport)))
  ),
  group_sizes AS (
    SELECT *, count(*) OVER (PARTITION BY gov_key, sport_key, ranking_points, wins) AS peer_count
    FROM entrants
  ),
  matches AS (
    SELECT h.team_id AS home_team, a.team_id AS away_team, b.final_outcome
    FROM public.bookings b
    JOIN group_sizes h ON h.team_id = b.player_team_id AND h.peer_count > 1
    JOIN group_sizes a ON a.team_id = b.opponent_team_id
      AND a.gov_key = h.gov_key AND a.sport_key = h.sport_key AND a.ranking_points = h.ranking_points AND a.wins = h.wins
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
         dense_rank() OVER (
           PARTITION BY s.gov_key, s.sport_key
           ORDER BY s.ranking_points DESC, s.wins DESC, s.h2h DESC, s.matches_played ASC
         )::int,
         row_number() OVER (
           PARTITION BY s.gov_key, s.sport_key
           ORDER BY s.ranking_points DESC, s.wins DESC, s.h2h DESC, s.matches_played ASC, s.team_id
         )::int,
         count(*) OVER (
           PARTITION BY s.gov_key, s.sport_key, s.ranking_points, s.wins, s.h2h, s.matches_played
         ) > 1
  FROM scored s;
$$;

REVOKE ALL ON FUNCTION public.vsp_monthly_league_rows(uuid,text,text,text) FROM PUBLIC, anon, authenticated;

