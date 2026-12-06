import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';

const db = new PGlite();
await db.exec(`
  CREATE ROLE anon; CREATE ROLE authenticated;
  CREATE FUNCTION public.vsp_get_active_season() RETURNS TABLE(id uuid)
    LANGUAGE sql AS $$ SELECT '11111111-1111-1111-1111-111111111111'::uuid $$;
  CREATE FUNCTION public.vsp_cairo_month_key(timestamptz) RETURNS text
    LANGUAGE sql AS $$ SELECT to_char($1 at time zone 'Africa/Cairo','YYYY-MM') $$;
  CREATE TABLE public.teams(id uuid PRIMARY KEY, name text, logo_url text);
  CREATE TABLE public.team_season_progress(team_id uuid, season_id uuid, current_shield text);
  CREATE TABLE public.team_monthly_rankings(team_id uuid, season_id uuid, month_key text, governorate text, sport_type text,
    ranking_points int, matches_played int, wins int, draws int, losses int);
  CREATE TABLE public.bookings(player_team_id uuid, opponent_team_id uuid, final_outcome text, booking_type text,
    match_result_status text, gamification_processed bool, gamification_summary jsonb);

  INSERT INTO public.teams SELECT ('22222222-2222-2222-2222-22222222222' || i)::uuid, n, ''
    FROM (VALUES (1,'Alpha'),(2,'Bravo'),(3,'First loss'),(4,'Unplayed'),(5,'Basketball'),(6,'Other city')) AS t(i,n);
  INSERT INTO team_monthly_rankings SELECT id,'11111111-1111-1111-1111-111111111111','2027-01',g,s,p,m,w,d,l
    FROM teams JOIN (VALUES ('Alpha','Aswan','Football',9,6,3,0,3),('Bravo','Aswan','Football',9,5,3,0,2),
      ('First loss','Aswan','Football',0,1,0,0,1),('Unplayed','Aswan','Football',0,0,0,0,0),
      ('Basketball','Aswan','Basketball',12,4,4,0,0),('Other city','Cairo','Football',12,4,4,0,0)
    ) AS t(n,g,s,p,m,w,d,l) ON teams.name=t.n;
  INSERT INTO bookings SELECT a.id,b.id,result,'challenge',state,true,
    jsonb_build_object('official_season',true,'season_id','11111111-1111-1111-1111-111111111111','month_key',m)
    FROM teams a, teams b, (VALUES ('homeWin','confirmed','2027-01'),('awayWin','pending','2027-01'),
      ('awayWin','confirmed','2027-02')) AS t(result,state,m) WHERE a.name='Alpha' AND b.name='Bravo';
`);
for (const migration of process.argv.slice(2)) {
  await db.exec(readFileSync(migration, 'utf8'));
}
const fetch = async (sport='Football', limit=100, offset=0) => (await db.query(
  "SELECT public.get_monthly_league_standings('2027-01','Aswan',$1,$2,$3) AS x", [sport,limit,offset]
)).rows[0].x.teams;
assert.deepEqual((await fetch()).map(x=>x.team_name), ['Alpha','Bravo','First loss']);
assert.deepEqual((await fetch()).map(x=>x.head_to_head_points), [3,0,0]);
assert.deepEqual((await fetch()).map(x=>x.ranking_points),[9,9,0]);
assert.deepEqual((await fetch()).map(x=>x.matches_played),[6,5,1]);
assert.equal((await fetch('Basketball',1))[0].rank,1);
assert.equal((await fetch('Football',1,1))[0].team_name,'Bravo');
await db.exec("UPDATE public.team_monthly_rankings SET wins=4 WHERE team_id=(SELECT id FROM teams WHERE name='Bravo')");
assert.equal((await fetch())[0].team_name,'Bravo');
await db.exec("UPDATE public.team_monthly_rankings SET wins=3 WHERE team_id=(SELECT id FROM teams WHERE name='Bravo'); DELETE FROM public.bookings");
assert.equal((await fetch())[0].team_name,'Bravo');
await db.exec("UPDATE public.team_monthly_rankings SET matches_played=5 WHERE team_id=(SELECT id FROM teams WHERE name='Alpha')");
assert.deepEqual((await fetch()).map(x=>x.rank),[1,1,2]);
assert.deepEqual((await fetch()).map(x=>x.needs_tie_review),[true,true,false]);
await db.exec('SET ROLE anon');
assert.equal((await fetch()).length,3);
await assert.rejects(
  db.query("SELECT * FROM public.vsp_monthly_league_rows(NULL,NULL,NULL,NULL)"),
  /permission denied/
);
await db.close();
console.log('PASS: zero-point first loss, unplayed exclusion, sport-before-page, scope, confirmed H2H, wins/fewest, shared exact tie, read-only role separation.');
