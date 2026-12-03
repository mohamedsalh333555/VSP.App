import {PGlite} from "@electric-sql/pglite";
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
create table competitive_reward_periods(id uuid primary key, season_id uuid not null, month_keys text[] not null, participating_governorates text[] not null, status text not null, funding_source text not null, prize_config jsonb not null, budget_cap_egp numeric not null, max_repeat_opponent_matches integer, sponsor_stadium_id uuid, eligible_time_windows jsonb, ends_at timestamptz, snapshot_frozen_at timestamptz, updated_at timestamptz);
create table competitive_period_snapshots(period_id uuid,team_id uuid,governorate text,final_rank int,ranking_points int,wins int,draws int,losses int,matches_played int,tie_break_resolved bool,tie_break_note text,unique(period_id,team_id));
create table season_reward_entitlements(season_id uuid,period_id uuid,team_id uuid,governorate text,rank_position int,zone_type text,reward_type text,cash_amount_egp integer,max_voucher_value_egp integer,status text,payout_status text,idempotency_key text unique,sponsor_stadium_id uuid,funding_source text,eligible_time_windows jsonb,expires_at timestamptz);
create table competitive_reward_audit_logs(period_id uuid,actor_user_id uuid,action text,new_state jsonb);
create table teams(id uuid primary key,name text,logo_url text,sport_type text);
create table team_season_progress(team_id uuid,season_id uuid,current_shield text);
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
console.log('PASS: cash preview and frozen snapshot; all 10 awards; EGP 1,450 cap; zero vouchers; idempotency; invalid budget rejected with zero writes; legacy rules unchanged.');
await db.close();
