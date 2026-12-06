import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { PGlite } from '@electric-sql/pglite';

const source = (name) => readFileSync(new URL(name, import.meta.url), 'utf8');
const migration = (name) => source('../../supabase/migrations/' + name);
const payoutFixture = source('./owner_payout_invariants.mjs').match(/await db\.exec\(`([\s\S]+?)`\);/)?.[1];
const tournamentFixture = source('./strongest_team_paid_seat_reservations.mjs').match(/await db\.exec\(`([\s\S]+?)`\);/)?.[1];
assert.ok(payoutFixture?.includes('CREATE TABLE payout_settlements'));
assert.ok(tournamentFixture?.includes('CREATE TABLE strongest_team_events'));
const teamFixture = source('./team_captaincy_invariants.mjs').match(/const setup = `([\s\S]+?)`;/)?.[1];
assert.ok(teamFixture?.includes('CREATE TABLE public.championships'));


const db = new PGlite();
const id = n => '10000000-0000-4000-8000-' + String(n).padStart(12, '0');
const scalar = async (sql, args = []) => (await db.query(sql, args)).rows[0]?.value;
const season = id(1);
const admin = id(2);
const owner = id(3);
const captain = id(20);
const paidEvent = id(200);
const freeEvent = id(201);
const month = '2020-01';

try {
  await db.exec(payoutFixture);
  // Both former isolated fixtures share one schema. Only their duplicate
  // fixture-only auth declarations are skipped, not any production migration.
  const teamTables = teamFixture.slice(teamFixture.indexOf('CREATE TABLE public.teams('), teamFixture.indexOf('CREATE TABLE public.bookings'));
  await db.exec(teamTables + 'CREATE TABLE public.championships(status text, joined_teams text[]);');
  const newTables = tournamentFixture.slice(tournamentFixture.indexOf('CREATE TABLE strongest_team_events'));
  const gameStubs = tournamentFixture.slice(
    tournamentFixture.indexOf('CREATE FUNCTION vsp_unlock_'),
    tournamentFixture.indexOf('CREATE TABLE teams'),
  );
  await db.exec(gameStubs + newTables);
  await db.exec(`
    CREATE FUNCTION public.vsp_cairo_month_key(timestamptz)
    RETURNS text LANGUAGE sql STABLE AS
    $$ SELECT to_char($1 AT TIME ZONE 'Africa/Cairo', 'YYYY-MM') $$;
    CREATE FUNCTION public.vsp_get_active_season()
    RETURNS TABLE(id uuid) LANGUAGE sql STABLE AS $$ SELECT '${season}'::uuid $$;
    CREATE TABLE competition_seasons (id uuid PRIMARY KEY, starts_at timestamptz, ends_at timestamptz);
    CREATE TABLE strongest_team_tests (id uuid PRIMARY KEY, event_id uuid, test_code text);
    ALTER TABLE strongest_team_scores ADD COLUMN test_id uuid, ADD COLUMN approved_at timestamptz;
    CREATE TABLE monthly_champion_awards (season_id uuid, month_key text, governorate text, status text);
    CREATE TABLE team_monthly_rankings (
      team_id uuid, season_id uuid, month_key text, governorate text, sport_type text,
      ranking_points int, matches_played int, wins int, draws int, losses int
    );
    ALTER TABLE users ADD COLUMN governorate text DEFAULT 'Aswan', ADD COLUMN profile_image_url text;
    ALTER TABLE team_season_progress ADD COLUMN current_shield text;
    ALTER TABLE bookings ADD COLUMN player_team_id uuid, ADD COLUMN opponent_team_id uuid,
      ADD COLUMN final_outcome text, ADD COLUMN match_result_status text,
      ADD COLUMN gamification_processed bool, ADD COLUMN gamification_summary jsonb;
  `);

  // Import the exact release candidate migrations in their actual timestamp order.
  const ordered = [
    '20261203221901_vsp_production_monthly_standings_parity.sql',
    '20261205010000_owner_payout_invariants.sql',
    '20261206000300_vsp_monthly_cash_rewards_review.sql',
    '20261206010000_strongest_team_event_capacity.sql',
    '20261206011000_strongest_team_paid_seat_reservations.sql',
    '20261206012000_strongest_paid_provider_mapping.sql',
    '20261206012500_vsp_monthly_league_cohort_isolation.sql',
    '20261206013000_team_captaincy_membership_invariants.sql',
    '20261206014000_vsp_strongest_team_result_readiness.sql',
  ];
  for (const name of ordered) await db.exec(migration(name));

  await db.query("INSERT INTO competition_seasons VALUES($1,'2020-01-01T00:00:00+02','2020-12-31T23:59:00+02')", [season]);
  for (let i = 0; i < 11; i++) {
    await db.transaction(async txn => {
      await txn.query("INSERT INTO users(id,role,name,is_blocked) VALUES($1,'player','Fixture captain',false)", [id(20+i)]);
      await txn.query('INSERT INTO teams(id,captain_id,name) VALUES($1,$2,$3)', [id(100+i),id(20+i),'Fixture team '+i]);
      await txn.query('INSERT INTO team_members(team_id,user_id) VALUES($1,$2)',[id(100+i),id(20+i)]);
    });
    await db.query('INSERT INTO team_monthly_rankings VALUES($1,$2,$3,$4,$5,$6,1,$7,0,0)', [
      id(100+i), season, month, 'Aswan', i === 10 ? 'basketball' : 'football',
      i === 10 ? 999 : 30-i*3, i < 9 ? 1 : 0,
    ]);
  }
  for (let i = 1; i < 5; i++) {
    await db.query("INSERT INTO users(id,role,name,is_blocked) VALUES($1,'player','Fixture player',false)", [id(90+i)]);
    await db.query('INSERT INTO team_members(team_id,user_id) VALUES($1,$2)', [id(100),id(90+i)]);
  }
  await assert.rejects(
    db.query("INSERT INTO teams(id,captain_id,name) VALUES($1,$2,'Not a second team')",[id(175),captain]),
    e=>e.code==='23505'||String(e.message).includes('CAPTAIN'),
  );

  await db.exec('SET ROLE anon');
  const publicRows = await scalar("SELECT get_monthly_league_standings($1,'Aswan','football',50,0) AS value", [month]);
  assert.equal(publicRows.teams.length, 10);
  assert.deepEqual(publicRows.teams.map(t=>t.rank), [1,2,3,4,5,6,7,8,9,10]);
  assert.equal(publicRows.teams.at(-1).ranking_points, 3);
  const allSports = await scalar("SELECT get_monthly_league_standings($1,'Aswan',NULL,50,0) AS value",[month]);
  assert.equal(allSports.teams.find(t=>t.sport_type==='basketball').rank,1);
  assert.deepEqual(allSports.teams.filter(t=>t.sport_type==='football'),publicRows.teams);
  await assert.rejects(scalar("SELECT vsp_monthly_reward_review.freeze_snapshot($1,'Aswan') AS value",[month]), e => e.code === '42501');
  await db.exec('RESET ROLE');

  const freeze = () => scalar("SELECT vsp_monthly_reward_review.freeze_snapshot($1,'Aswan') AS value", [month]);
  assert.equal((await freeze()).error, 'MONTHLY_REVIEW_DISABLED');
  await db.query("INSERT INTO vsp_monthly_reward_review.review_periods VALUES ($1,'aswan',$2,1450,true)", [month, season]);
  const frozen = await freeze();
  const snapshot = frozen.snapshot ?? frozen;
  const winners = snapshot.rows;
  assert.equal(snapshot.cash_total_egp,1450);
  assert.ok(Array.isArray(winners), JSON.stringify(frozen));
  assert.deepEqual(winners.map(x=>x.team_id), publicRows.teams.map(x=>x.team_id));
  assert.equal(await scalar('SELECT count(*)::int AS value FROM monthly_champion_awards'),0);
  const replayedFreeze=await freeze();
  assert.equal(replayedFreeze.replayed,true);
  assert.deepEqual(replayedFreeze.rows,frozen.rows);

  await db.query("INSERT INTO users(id,role,name,p2p_instapay,is_blocked) VALUES($1,'owner','Fixture owner','fixture-account.invalid',false),($2,'admin','Fixture admin',NULL,false)", [owner, admin]);
  await db.query("INSERT INTO bookings(owner_id,total_price,platform_fee,payment_source,payment_method,is_paid,payment_status,status,booking_type,end_time) VALUES ($1,100,5,'online','card',true,'paid','completed','regular',now()-interval '1 day')", [owner]);
  await db.query("SELECT set_config('fixture.uid',$1,false), set_config('fixture.role','authenticated',false)", [admin]);
  const record = () => scalar("SELECT admin_record_payout_settlement_atomic($1,50,'instapay','fixture-receipt-1') AS value", [owner]);
  const first = await record();
  const replay = await record();
  assert.equal(first.success, true, JSON.stringify(first));
  assert.equal(replay.idempotent, true);
  assert.equal(await scalar('SELECT count(*)::int AS value FROM payout_settlements'),1);

  for (const [event,fee] of [[paidEvent,50],[freeEvent,0]]) {
    await db.query("INSERT INTO strongest_team_events(id,season_id,max_teams,required_players,status,entry_fee_egp) VALUES($1,$2,1,5,'registration_open',$3)", [event,season,fee]);
  }
  await db.query("SELECT set_config('fixture.uid',$1,false)",[captain]);
  const join = event=>scalar('SELECT join_strongest_team_event_atomic($1,$2,$3,$4) AS value', [
    event,id(100),[captain,id(91),id(92),id(93),id(94)],captain,
  ]);
  assert.equal((await join(paidEvent)).error,'STRONGEST_TEAM_PAID_CHECKOUT_UNAVAILABLE');
  assert.equal((await join(freeEvent)).success,true);
  assert.equal(await scalar('SELECT confirmed_team_count(e) AS value FROM strongest_team_events e WHERE id=$1',[freeEvent]),1);
  assert.equal(await scalar('SELECT count(*)::int AS value FROM strongest_team_orders'),0);
  assert.deepEqual(
    await scalar("SELECT resolve_strongest_paid_callback('1234','STRONGEST_UNKNOWN') AS value"),
    { kind:'none' },
  );
  await db.query("SELECT set_config('fixture.uid',$1,false)",[admin]);
  const finalize = () => scalar('SELECT admin_finalize_strongest_team_event_atomic($1) AS value',[freeEvent]);
  assert.equal((await finalize()).error,'NOT_ONGOING');
  await db.query("UPDATE strongest_team_events SET status='ongoing' WHERE id=$1",[freeEvent]);
  assert.equal((await finalize()).error,'INCOMPLETE_TESTS');
  assert.equal(await scalar('SELECT count(*)::int AS value FROM team_xp_ledger'),0);
  console.log('PASS: one isolated DB, public/prize ranking parity, no award issued, one ledger for replay, free signup, paid gate, and no premature XP');
} finally {
  await db.close();
}
