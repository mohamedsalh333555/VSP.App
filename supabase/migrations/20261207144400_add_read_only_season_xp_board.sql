-- Read-only Season XP projection. Do not grant access to teams.is_active.
CREATE OR REPLACE FUNCTION public.get_season_xp_board(
  p_governorate text DEFAULT NULL,
  p_sport text DEFAULT NULL,
  p_own_team_ids uuid[] DEFAULT '{}'::uuid[]
) RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  WITH season AS (
    SELECT id, year_number
    FROM public.competition_seasons
    WHERE auth.uid() IS NOT NULL AND status = 'active'
    ORDER BY starts_at DESC, id
    LIMIT 1
  ),
  ranked AS (
    SELECT
      p.team_id,
      p.total_xp,
      p.current_shield,
      p.weighted_challenges_count,
      jsonb_build_object('name', t.name, 'logo_url', t.logo_url) AS team,
      CASE WHEN p.total_xp > 0 THEN
        rank() OVER (ORDER BY p.total_xp DESC)::int
      END AS rank
    FROM season s
    JOIN public.team_season_progress p ON p.season_id = s.id
    JOIN public.teams t ON t.id = p.team_id
    WHERE t.is_active AND t.is_official
      AND (NULLIF(btrim(p_governorate), '') IS NULL
        OR lower(btrim(p_governorate)) = lower(btrim(t.governorate)))
      AND (NULLIF(btrim(p_sport), '') IS NULL
        OR lower(btrim(p_sport)) = lower(btrim(t.sport_type)))
  ),
  top_teams AS (
    SELECT *
    FROM ranked
    WHERE rank IS NOT NULL
    ORDER BY rank, team_id
    LIMIT 50
  )
  SELECT jsonb_build_object(
    'season_year', (SELECT year_number FROM season),
    'leaders', COALESCE((SELECT jsonb_agg(to_jsonb(l) ORDER BY l.rank, l.team_id)
      FROM top_teams l), '[]'::jsonb),
    'own_teams', COALESCE((SELECT jsonb_agg(to_jsonb(r) ORDER BY r.rank NULLS LAST, r.team_id)
      FROM ranked r
      WHERE r.team_id = ANY(p_own_team_ids[1:20])
        AND EXISTS (
          SELECT 1 FROM public.team_members tm
          WHERE tm.team_id = r.team_id AND tm.user_id = auth.uid()
        )), '[]'::jsonb)
  );
$$;

REVOKE ALL ON FUNCTION public.get_season_xp_board(text, text, uuid[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_season_xp_board(text, text, uuid[]) TO authenticated;
