-- Recognize the canonical six team shields in the legacy demo schema.
-- Do not backfill season history, reissue awards, or change challenge weighting.
DO $migration$
DECLARE
  v_name text;
  v_column text;
  v_definition text;
BEGIN
  FOR v_name, v_column IN SELECT * FROM (VALUES
    ('team_season_progress_current_shield_check','current_shield'),
    ('team_season_progress_highest_shield_reached_check','highest_shield_reached')
  ) AS checks(name, column_name)
  LOOP
    SELECT pg_get_constraintdef(oid)
    INTO v_definition
    FROM pg_constraint
    WHERE conrelid = 'public.team_season_progress'::regclass
      AND conname = v_name AND contype = 'c';
    IF v_definition IS NULL THEN
      RAISE EXCEPTION 'Missing shield constraint: %', v_name;
    ELSIF strpos(v_definition, '''platinum''') = 0 THEN
      IF strpos(v_definition, '''silver''') = 0 THEN
        RAISE EXCEPTION 'Unexpected legacy shield constraint: %', v_name;
      END IF;
      -- Keep older silver records valid while allowing new Platinum writes.
      EXECUTE format('ALTER TABLE public.team_season_progress DROP CONSTRAINT %I', v_name);
      EXECUTE format(
        'ALTER TABLE public.team_season_progress ADD CONSTRAINT %I CHECK (%I IN
         (''none'', ''silver'', ''gold'', ''platinum'', ''diamond'', ''elite'', ''legendary'', ''immortal''))',
        v_name, v_column
      );
    END IF;
  END LOOP;
END;
$migration$;

CREATE OR REPLACE FUNCTION public.vsp_compute_shield_tier(
  p_season_xp numeric,
  p_weighted_challenges numeric
)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path TO ''
AS $tier$
  SELECT CASE
    WHEN coalesce(p_season_xp, 0) >= 15000 AND coalesce(p_weighted_challenges, 0) >= 60 THEN 'immortal'
    WHEN coalesce(p_season_xp, 0) >= 12000 THEN 'legendary'
    WHEN coalesce(p_season_xp, 0) >= 8000 THEN 'elite'
    WHEN coalesce(p_season_xp, 0) >= 5000 THEN 'diamond'
    WHEN coalesce(p_season_xp, 0) >= 3000 THEN 'platinum'
    WHEN coalesce(p_season_xp, 0) >= 1500 THEN 'gold'
    ELSE 'none'
  END;
$tier$;

CREATE OR REPLACE FUNCTION public.vsp_shield_rank_order(p_shield text)
RETURNS integer
LANGUAGE sql
IMMUTABLE
SET search_path TO ''
AS $rank$
  SELECT CASE coalesce(p_shield, 'none')
    WHEN 'immortal' THEN 6 WHEN 'legendary' THEN 5 WHEN 'elite' THEN 4
    WHEN 'diamond' THEN 3 WHEN 'platinum' THEN 2 WHEN 'gold' THEN 1
    WHEN 'silver' THEN 1
    ELSE 0
  END;
$rank$;
