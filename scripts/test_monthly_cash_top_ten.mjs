import {PGlite} from '@electric-sql/pglite';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const db = new PGlite();
await db.exec(`
create role anon; create role authenticated;
create schema auth;
create function auth.uid() returns uuid language sql as $$ select null::uuid $$;
create function public.require_active_admin_actor() returns void language sql as $$ select null::void $$;
create function public.vsp_get_active_season() returns table(id uuid) language sql as $$ select '11111111-1111-1111-1111-111111111111'::uuid $$;
create function public.vsp_cairo_month_key(timestamptz) returns text language sql as $$ select to_char($1 at time zone 'Africa/Cairo','YYYY-MM') $$;
create table competitive_reward_periods(id uuid primary key, season_id uuid not null, month_keys text[] not null, participating_governorates text[] not null, status text not null, funding_source text not null, prize_config jsonb not null, budget_cap_egp numeric not null, max_repeat_opponent_matches integer, starts_at timestamptz, is_official_live boolean default true, sponsor_stadium_id uuid, eligible_time_windows jsonb, ends_at timestamptz, snapshot_frozen_at timestamptz, updated_at timestamptz);
create table competitive_period_snapshots(period_id uuid,team_id uuid,governorate text,final_rank int,ranking_points int,wins int,draws int,losses int,matches_played int,tie_break_resolved bool,tie_break_note text,unique(period_id,team_id));
create table season_reward_entitlements(season_id uuid,period_id uuid,team_id uuid,governorate text,rank_position int,zone_type text,reward_type text,cash_amount_egp integer,max_voucher_value_egp integer,status text,payout_status text,idempotency_key text unique,sponsor_stadium_id uuid,funding_source text,eligible_time_windows jsonb,expires_at timestamptz);
create table competitive_reward_audit_logs(period_id uuid,actor_user_id uuid,action text,new_state jsonb);
create table teams(id uuid primary key,name text,logo_url text,sport_type text);
create table team_season_progress(team_id uuid,season_id uuid,current_shield text);
create table bookings(player_team_id uuid, opponent_team_id uuid, final_outcome text, booking_type text, match_result_status text, gamification_processed bool, gamification_summary jsonb);
create table team_season_opponents(team_id uuid,season_id uuid,matches_count int);
create table team_monthly_rankings(team_id uuid,season_id uuid,month_key text,governorate text,sport_type text,ranking_points int,matches_played int,wins int,draws int,losses int);
insert into teams select gen_random_uuid(), 'Team '||s, '', 'Football' from generate_series(1,11) s;
insert into team_monthly_rankings select id,'11111111-1111-1111-1111-111111111111','2027-01','Aswan','Football',100-s,40,20,1,19 from (select id,row_number() over (order by name)::int s from teams) t;
insert into competitive_reward_periods(id,season_id,month_keys,participating_governorates,status,funding_source,prize_config,budget_cap_egp,ends_at)
select ('22222222-2222-2222-2222-22222222222'||i)::uuid,'11111111-1111-1111-1111-111111111111',array['2027-01'],array['Aswan'],'under_review','vsp',
case when i=2 then '{"cash":{"1":500,"2":350,"3":250,"4":220,"5":180}}'::jsonb else '{"policy":"monthly_cash_top_ten_v1"}'::jsonb end,
case i when 1 then 1450 when 2 then 2100 else 1449 end, '2027-02-01'
from generate_series(1,3) i;
`);
await db.exec(readFileSync(process.argv[2], 'utf8'));
await db.exec(readFileSync(process.argv[3], 'utf8'));
const id=i=>'22222222-2222-2222-2222-22222222222'+i;
const query=async (sql,p=[]) =>(await db.query(sql,p)).rows;
const live=async (i)=>(await query('select public.get_canonical_competitive_ranking($1,\'Aswan\') as j',[id(i)]))[0].j.teams;
const generate=async (i)=>(await query('select public.admin_generate_period_snapshot_and_entitlements($1) as j',[id(i)]))[0].j;
assert.deepEqual((await live(1)).map(x=>x.expected_cash_egp),[400,200,150,100,100,100,100,100,100,100,0]);
assert.equal((await live(1))[9].reward_zone,'cash_rewards');
assert.equal((await live(1))[10].reward_zone,'competition');
const result=await generate(1);
assert.equal(result.success,true);
assert.equal(result.entitlements,10);
assert.equal(result.cash_total_egp,1450);
assert.equal(result.free_hours_count,0);
assert.deepEqual((await query("select cash_amount_egp from season_reward_entitlements where period_id=$1 and reward_type='cash' order by rank_position",[id(1)])).map(x=>x.cash_amount_egp),[400,200,150,100,100,100,100,100,100,100]);
assert.equal((await generate(1)).error,'ENTITLEMENTS_ALREADY_GENERATED');
await query("update competitive_reward_periods set status='finalized' where id=$1",[id(1)]);
assert.equal((await live(1))[9].expected_cash_egp,100);
assert.equal((await live(2))[9].reward_zone,'free_booking');
const legacy=await generate(2);
assert.equal(legacy.success,true);
assert.equal(legacy.cash_total_egp,1500);
assert.equal(legacy.free_hours_count,5);
assert.equal((await generate(3)).error,'INVALID_MONTHLY_CASH_PERIOD');
assert.equal((await query('select count(*)::int as n from season_reward_entitlements where period_id=$1',[id(3)]))[0].n,0);
const monthly = async (sport = 'Football') => (await query(
  "select public.get_monthly_competitive_ranking('2027-01','Aswan',$1,100,0) as j", [sport]
))[0].j;
assert.equal((await monthly()).cash_pool_egp,1450);
assert.equal((await monthly()).teams[9].expected_cash_egp,100);
await db.exec(`
  insert into teams values
    ('33333333-3333-3333-3333-333333333331','Not played','','Football'),
    ('33333333-3333-3333-3333-333333333332','First loss','','Football'),
    ('33333333-3333-3333-3333-333333333333','Basketball team','','Basketball');
  insert into team_monthly_rankings values
    ('33333333-3333-3333-3333-333333333331','11111111-1111-1111-1111-111111111111','2027-01','Aswan','Football',0,0,0,0,0),
    ('33333333-3333-3333-3333-333333333332','11111111-1111-1111-1111-111111111111','2027-01','Aswan','Football',0,1,0,0,1),
    ('33333333-3333-3333-3333-333333333333','11111111-1111-1111-1111-111111111111','2027-01','Aswan','Basketball',999,1,1,0,0);
  update competitive_reward_periods set is_official_live=false;
  update team_monthly_rankings r set ranking_points=110, wins=20, matches_played=case t.name when 'Team 1' then 9 else 8 end
  from teams t where r.team_id=t.id and t.name in ('Team 1','Team 2');
  insert into bookings
  select h.id,a.id,'homeWin','challenge','confirmed',true,
     '{"official_season":true,"season_id":"11111111-1111-1111-1111-111111111111","month_key":"2027-01"}'
  from teams h,teams a where h.name='Team 1' and a.name='Team 2';
  insert into bookings
  select h.id,a.id,'awayWin','challenge','pending',true,
     '{"official_season":true,"season_id":"11111111-1111-1111-1111-111111111111","month_key":"2027-01"}'
  from teams h,teams a where h.name='Team 1' and a.name='Team 2';
`);
let league=(await monthly()).teams;
assert.equal(league[0].team_name,'Team 1'); // confirmed H2H before fewer matches
assert.equal(league[0].head_to_head_points,3);
assert.equal(league[1].head_to_head_points,0); // pending ignored
assert(!league.some(x=>x.team_name==='Not played'));
assert(!league.some(x=>x.team_name==='Basketball team'));
assert(league.some(x=>x.team_name==='First loss' && x.ranking_points===0 && x.matches_played===1));
assert.equal((await monthly('Basketball')).teams[0].rank,1);
await db.exec("update team_monthly_rankings set wins=21 where team_id=(select id from teams where name='Team 2')");
assert.equal((await monthly()).teams[0].team_name,'Team 2'); // wins before H2H
await db.exec("update bookings set gamification_processed=false; update team_monthly_rankings set wins=20 where team_id=(select id from teams where name='Team 2')");
assert.equal((await monthly()).teams[0].team_name,'Team 2'); // fewer games when H2H ties
await db.exec(`
 update team_monthly_rankings set matches_played=8 where team_id=(select id from teams where name='Team 1');
 insert into competitive_reward_periods(id,season_id,month_keys,participating_governorates,status,funding_source,prize_config,budget_cap_egp)
 values ('22222222-2222-2222-2222-222222222224','11111111-1111-1111-1111-111111111111',array['2027-01'],array['Aswan'],'under_review','vsp','{"policy":"monthly_cash_top_ten_v1"}',1450);
`);
league=(await monthly()).teams;
assert.deepEqual(league.slice(0,3).map(x=>x.rank),[1,1,3]);
assert(league[0].needs_tie_review && league[1].needs_tie_review);
assert.equal((await generate(4)).error,'UNRESOLVED_MONTHLY_REWARD_TIE');
assert.equal((await query('select count(*)::int as n from season_reward_entitlements where period_id=$1',[id(4)]))[0].n,0);
console.log('PASS: eligibility at 0 points; no unplayed teams; sport before ranking; confirmed head-to-head; wins before head-to-head; fewer games; exact tie blocks cash.');
console.log('PASS: cash preview and frozen snapshot; all 10 awards; EGP 1,450 cap; zero vouchers; idempotency; invalid budget rejected with zero writes; legacy rules unchanged.');
await db.close();
