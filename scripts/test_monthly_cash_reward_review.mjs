import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';

// Usage: run in a disposable workspace with @electric-sql/pglite installed;
// node scripts/test_monthly_cash_reward_review.mjs <this migration> <canonical parity migration>
const BL_SCHEMA = String.raw`
CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
CREATE FUNCTION public.vsp_get_active_season() RETURNS TABLE(id uuid)
 LANGUAGE sql AS $$ SELECT '11111111-1111-1111-1111-111111111111'::uuid $$;
CREATE FUNCTION public.vsp_cairo_month_key(timestamptz) RETURNS text
 LANGUAGE sql AS $$ SELECT to_char($1 AT TIME ZONE 'Africa/Cairo', 'YYYY-MM') $$;
CREATE TABLE public.competition_seasons
 (id uuid PRIMARY KEY, starts_at timestamptz NOT NULL, ends_at timestamptz NOT NULL);
CREATE TABLE public.monthly_champion_awards
 (season_id uuid NOT NULL, month_key text NOT NULL, governorate text NOT NULL, status text NOT NULL);
CREATE TABLE public.teams(id uuid PRIMARY KEY, name text, logo_url text);
CREATE TABLE public.team_season_progress(team_id uuid, season_id uuid, current_shield text);
CREATE TABLE public.team_monthly_rankings(team_id uuid, season_id uuid, month_key text, governorate text,
 sport_type text, ranking_points int, matches_played int, wins int, draws int, losses int);
CREATE TABLE public.bookings(player_team_id uuid, opponent_team_id uuid, final_outcome text, booking_type text,
 match_result_status text, gamification_processed bool, gamification_summary jsonb);
INSERT INTO public.competition_seasons VALUES ('11111111-1111-1111-1111-111111111111', '2020-01-01 00:00+02', '2020-12-31 23:59+02');
INSERT INTO public.teams SELECT ('22222222-2222-2222-2222-2222222222' || lpad(i::text, 2, '0'))::uuid, 'Team ' || i, NULL
 FROM generate_series(1,12) i;
INSERT INTO public.team_monthly_rankings
 SELECT id, '11111111-1111-1111-1111-111111111111', '2020-01', 'Aswan',
 CASE WHEN i=12 THEN 'basketball' ELSE 'football' END, (11-i)*3 + CASE WHEN i=12 THEN 1000 ELSE 3 END,
 1, 1, 0, 0
 FROM (SELECT id, row_number() OVER (ORDER BY id)::int i FROM public.teams) t;
`;
const REVIEW_SQL = readFileSync(process.argv[2], 'utf8');
const PARITY_SQL = readFileSync(process.argv[3], 'utf8');
const db = new PGlite();
const scalar = async (sql, params = []) => (await db.query(sql, params)).rows[0]?.value;
const season = '11111111-1111-1111-1111-111111111111';
const freeze = (month = '2020-01', governorate = 'Aswan') =>
  scalar('SELECT vsp_monthly_reward_review.freeze_snapshot($1, $2) AS value', [month, governorate]);
const enable = (month = '2020-01', cap = 1450) =>
  db.query('INSERT INTO vsp_monthly_reward_review.review_periods VALUES ($1, $2, $3, $4, true)',
    [month, 'aswan', season, cap]);
const snapshots = () =>
  scalar('SELECT count(*)::int AS value FROM vsp_monthly_reward_review.frozen_snapshots');
const firstId = '22222222-2222-2222-2222-222222222201';

try {
  await db.exec(BL_SCHEMA);
  await db.exec(REVIEW_SQL);
  assert.deepEqual(await freeze(), { success: false, error: 'MONTHLY_REVIEW_DISABLED' });
  assert.equal(await snapshots(), 0);
  assert.equal(await scalar('SELECT count(*)::int AS value FROM vsp_monthly_reward_review.review_periods'), 0);
  assert.equal((await freeze('2020-99')).error, 'INVALID_MONTHLY_REVIEW_SCOPE');
  assert.equal((await freeze('2020-01', '  ')).error, 'INVALID_MONTHLY_REVIEW_SCOPE');

  for (const role of ['anon', 'authenticated', 'service_role']) {
    assert.equal(await scalar("SELECT has_schema_privilege($1,'vsp_monthly_reward_review','USAGE') AS value", [role]), false);
    assert.equal(await scalar("SELECT has_table_privilege($1,'vsp_monthly_reward_review.frozen_snapshots','INSERT') AS value", [role]), false);
    assert.equal(await scalar("SELECT has_function_privilege($1,'vsp_monthly_reward_review.freeze_snapshot(text,text)','EXECUTE') AS value", [role]), false);
  }
  assert.equal(await scalar("SELECT relrowsecurity AS value FROM pg_class WHERE oid='vsp_monthly_reward_review.frozen_snapshots'::regclass"), true);

  await enable();
  assert.equal((await freeze()).error, 'CANONICAL_MONTHLY_STANDINGS_UNAVAILABLE');
  assert.equal(await snapshots(), 0);
  await db.exec(PARITY_SQL);

  await enable('2020-02', 1449);
  assert.equal((await freeze('2020-02')).error, 'MONTHLY_REVIEW_BUDGET_INSUFFICIENT');
  assert.equal(await snapshots(), 0);
  await enable('9998-12');
  assert.equal((await freeze('9998-12')).error, 'CAIRO_MONTH_NOT_CLOSED');
  await enable('2019-01');
  assert.equal((await freeze('2019-01')).error, 'MONTHLY_REVIEW_SEASON_MISMATCH');

  await assert.rejects(() => db.query('INSERT INTO vsp_monthly_reward_review.review_periods VALUES ($1, $2, $3, $4, true)',
    ['2020-01','cairo',season,1450]), /duplicate key/);
  await assert.rejects(() => enable('2020-04',1451), /check constraint/);

  await db.exec("INSERT INTO public.monthly_champion_awards VALUES ('11111111-1111-1111-1111-111111111111','2020-01',' ASWAN ','redeemed')");
  assert.equal((await freeze()).error, 'LEGACY_AWARD_OVERLAP');
  assert.equal(await scalar("SELECT status AS value FROM public.monthly_champion_awards"), 'redeemed');
  assert.equal(await snapshots(), 0);
  await db.exec("UPDATE public.monthly_champion_awards SET month_key='2020-03'");
  await enable('2020-03');
  assert.equal((await freeze('2020-03')).error, 'LEGACY_AWARD_OVERLAP');

  // Tie at the cutoff must block all ten quotes, not choose row 10 by ID.
  await db.exec("UPDATE public.team_monthly_rankings SET ranking_points=6, wins=1 WHERE team_id='22222222-2222-2222-2222-222222222211'");
  assert.equal((await freeze()).error, 'UNRESOLVED_MONTHLY_REWARD_TIE');
  assert.equal(await snapshots(), 0);
  await db.exec("UPDATE public.team_monthly_rankings SET matches_played=0 WHERE team_id IN ('22222222-2222-2222-2222-222222222210','22222222-2222-2222-2222-222222222211')");
  assert.equal((await freeze()).error, 'MONTHLY_REVIEW_FEWER_THAN_TEN_TEAMS');
  assert.equal(await snapshots(), 0);
  await db.exec("UPDATE public.team_monthly_rankings SET matches_played=1, ranking_points=0, wins=0, losses=1 WHERE team_id='22222222-2222-2222-2222-222222222210'");

  const result = await freeze('2020-01', ' Aswan ');
  assert.equal(result.success, true);
  assert.equal(result.replayed, false);
  assert.equal(result.review_only, true);
  assert.equal(result.cash_total_egp, 1450);
  assert.equal(result.rows[0].team_id, firstId);
  assert.deepEqual(result.rows.map(x => x.rank), [1,2,3,4,5,6,7,8,9,10]);
  assert.deepEqual(result.rows.map(x => x.cash_egp), [400,200,150,100,100,100,100,100,100,100]);
  assert.equal(result.rows[9].ranking_points, 0, 'a confirmed loss-only team can qualify');
  assert.equal(result.rows[9].matches_played, 1);
  await db.exec("UPDATE public.team_monthly_rankings SET ranking_points=999 WHERE team_id='22222222-2222-2222-2222-222222222210'");
  const repeated = await freeze('2020-01','ASWAN');
  assert.equal(repeated.replayed, true);
  assert.deepEqual(repeated.rows, result.rows);
  assert.equal(await snapshots(), 1);
  assert.equal(await scalar("SELECT count(*)::int AS value FROM public.monthly_champion_awards"), 1);
  assert.equal(await scalar("SELECT status AS value FROM public.monthly_champion_awards"), 'redeemed');
  assert.equal(await scalar("SELECT to_regclass('public.season_reward_entitlements') IS NULL AS value"), true);
  console.log('PASS: default closed, roles blocked, canonical-only, legacy overlap, Cairo cutoff, budget + single cohort, unresolved tie, 10 ranks/EGP 1450, exact replay, no entitlements or legacy writes.');
} finally {
  await db.close();
}
