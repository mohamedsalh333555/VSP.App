-- Disposable database only. Minimal verified schema shape for the production-base functions.
CREATE ROLE anon;
CREATE ROLE authenticated;
CREATE ROLE service_role;
CREATE SCHEMA auth;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql AS $$ SELECT NULL::uuid $$;
CREATE FUNCTION public.require_active_admin_actor() RETURNS void LANGUAGE sql AS $$ SELECT NULL::void $$;
CREATE FUNCTION public.vsp_cairo_month_key(timestamptz) RETURNS text
 LANGUAGE sql AS $$ SELECT to_char($1 AT TIME ZONE 'Africa/Cairo', 'YYYY-MM') $$;

CREATE TABLE public.competition_seasons(id uuid PRIMARY KEY, starts_at timestamptz NOT NULL, ends_at timestamptz NOT NULL);
CREATE FUNCTION public.vsp_get_active_season() RETURNS SETOF public.competition_seasons
 LANGUAGE sql AS $$ SELECT * FROM public.competition_seasons $$;
CREATE FUNCTION public.vsp_unlock_achievement_if_new(uuid, uuid, text, text, text, text, text, text, text)
 RETURNS void LANGUAGE sql AS $$ SELECT NULL::void $$;
CREATE TABLE public.monthly_champion_awards(
  season_id uuid NOT NULL, month_key text NOT NULL, governorate text NOT NULL, team_id uuid NOT NULL,
  final_rank int NOT NULL, ranking_points int NOT NULL, wins int NOT NULL, draws int NOT NULL,
  losses int NOT NULL, matches_played int NOT NULL, status text NOT NULL,
  UNIQUE (season_id,month_key,governorate,team_id)
);
CREATE TABLE public.teams(id uuid PRIMARY KEY, name text, logo_url text);
CREATE TABLE public.team_season_progress(team_id uuid, season_id uuid, current_shield text);
CREATE TABLE public.team_monthly_rankings(
  team_id uuid, season_id uuid, month_key text, governorate text, sport_type text, ranking_points int,
  matches_played int, wins int, draws int, losses int,
  final_rank int, is_frozen boolean NOT NULL DEFAULT false, updated_at timestamptz
);
CREATE TABLE public.bookings(
  player_team_id uuid, opponent_team_id uuid, final_outcome text, booking_type text,
  match_result_status text, gamification_processed bool, gamification_summary jsonb
);
CREATE TABLE public.team_members(team_id uuid,user_id uuid);
CREATE TABLE public.notifications(user_id uuid,title text,body text,type text,created_at timestamptz);

INSERT INTO public.competition_seasons VALUES
 ('11111111-1111-1111-1111-111111111111','2020-01-01 00:00+02','2020-12-31 23:59+02');
INSERT INTO public.teams
 SELECT ('22222222-2222-2222-2222-2222222222' || lpad(i::text,2,'0'))::uuid,'Team ' || i,NULL
 FROM generate_series(1,11) i;
INSERT INTO public.team_monthly_rankings
 (team_id,season_id,month_key,governorate,sport_type,ranking_points,matches_played,wins,draws,losses)
 SELECT id,'11111111-1111-1111-1111-111111111111',m,'Aswan','football',(11-i)*3,1,
   CASE WHEN i=11 THEN 0 ELSE 1 END,0,CASE WHEN i=11 THEN 1 ELSE 0 END
 FROM (SELECT id,row_number() OVER (ORDER BY id)::int i FROM public.teams) t
 CROSS JOIN (VALUES ('2020-01'),('2020-02')) AS fixture_month(m);
