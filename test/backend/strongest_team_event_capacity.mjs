// npm install --no-save @electric-sql/pglite@0.6.1
// node test/backend/strongest_team_event_capacity.mjs
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict'; import {PGlite} from '@electric-sql/pglite';
const db=new PGlite();
try {
await db.exec(`
CREATE SCHEMA auth;
CREATE FUNCTION auth.uid() returns uuid language sql as $$ select nullif(current_setting('fixture.uid',true),'')::uuid $$;
CREATE FUNCTION require_active_admin_actor() returns void language sql as $$ select $$;
CREATE FUNCTION vsp_cairo_month_key(timestamptz) returns text language sql as $$ select '2026-12'::text $$;
CREATE FUNCTION vsp_unlock_achievement_if_new(uuid,uuid,text,text,text,text,text,text,text) returns void language sql as $$ select $$;
CREATE FUNCTION vsp_grant_tournament_mission_if_eligible(uuid,text,uuid,text) returns void language sql as $$ select $$;
CREATE FUNCTION vsp_refresh_team_season_state(uuid,uuid) returns void language sql as $$ select $$;
CREATE TABLE teams(id uuid primary key,captain_id uuid);
CREATE TABLE team_members(team_id uuid,user_id uuid);
CREATE TABLE strongest_team_events(id uuid primary key,season_id uuid, max_teams integer not null default 4 CHECK (max_teams=4), required_players integer check(required_players=5), status text,entry_fee_egp numeric,xp_distributed boolean default false,rules_locked boolean default false,best_gk_winner_user_id uuid,best_gk_winner_team_id uuid,updated_at timestamptz);
CREATE TABLE strongest_team_participants(id uuid default gen_random_uuid() primary key,event_id uuid,team_id uuid,captain_id uuid,selected_player_ids uuid[],goalkeeper_user_id uuid,fee_snapshot_egp numeric,payment_status text,registration_status text,final_rank integer CHECK (final_rank between 1 and 4),total_weighted_score numeric default 0,xp_awarded numeric default 0,registered_at timestamptz default now(),unique(event_id,team_id));
CREATE TABLE strongest_team_orders(id uuid default gen_random_uuid() primary key,order_reference text unique,event_id uuid,team_id uuid,captain_user_id uuid,selected_player_ids uuid[],goalkeeper_user_id uuid,amount numeric,payment_status text default 'pending',paymob_txn_id text,paymob_order_id text,updated_at timestamptz);
CREATE TABLE strongest_team_scores(event_id uuid, team_id uuid, weighted_points numeric);
CREATE TABLE team_xp_ledger(season_id uuid,team_id uuid,source_type text,source_ref_id text,idempotency_key text unique,xp_delta numeric,month_key text,reason text,metadata jsonb,created_by uuid);
CREATE TABLE team_season_progress(season_id uuid,team_id uuid,strongest_team_participations integer,strongest_team_wins integer,updated_at timestamptz);
CREATE TABLE system_audit_logs(action text,table_name text,record_id uuid,new_data jsonb,changed_by uuid,changed_by_role text,created_at timestamptz);
`);
await db.exec(readFileSync(new URL('../../supabase/migrations/20261206010000_strongest_team_event_capacity.sql',import.meta.url),'utf8'));
const id=(n)=>'10000000-0000-4000-8000-'+String(n).padStart(12,'0');
const one=async (sql,args=[]) => (await db.query(sql,args)).rows[0];
const small=id(1),big=id(2),paid=id(3);
for(const [e,max,fee] of [[small,2,0],[big,6,0],[paid,1,50]])await db.query("insert into strongest_team_events(id,season_id,max_teams,required_players,status,entry_fee_egp) values($1,$2,$3,5,'registration_open',$4)",[e,id(99),max,fee]);
for(let t=0;t<8;t++){const members=Array.from({length:5},(_,i)=>id(1000+t*10+i)); await db.query('insert into teams values($1,$2)',[id(100+t),members[0]]);for(const m of members)await db.query('insert into team_members values($1,$2)',[id(100+t),m]);}
const join=async(e,t)=>{const team=id(100+t),members=Array.from({length:5},(_,i)=>id(1000+t*10+i));await db.query("select set_config('fixture.uid',$1,false)",[members[0]]);return (await one('select join_strongest_team_event_atomic($1,$2,$3,$4) res',[e,team,members,members[0]])).res;};
const count=async e=>(await one('select confirmed_team_count(v) n from strongest_team_events v where id=$1',[e])).n;
assert.equal((await join(small,0)).success,true);
assert.equal((await join(small,0)).error,'ALREADY_REGISTERED');
assert.equal((await join(small,1)).success,true);
assert.equal((await join(small,2)).error,'EVENT_FULL');assert.equal(await count(small),2);
await assert.rejects(db.query('update strongest_team_events set max_teams=1 where id=$1',[small]),e=>e.code==='23514');
for(let i=0;i<6;i++)assert.equal((await join(big,i)).success,true);
assert.equal((await join(big,6)).error,'EVENT_FULL');assert.equal(await count(big),6);
const result=(await one('select admin_finalize_strongest_team_event_atomic($1) result',[big])).result;
assert.equal(result.teams_finalized,6);
const xp=(await db.query('select final_rank,xp_awarded from strongest_team_participants where event_id=$1 order by final_rank',[big])).rows;
assert.deepEqual(xp.map(r=>Number(r.xp_awarded)),[1400,1100,800,600,0,0]);
assert.equal((await one('select count(*)::integer n from team_xp_ledger')).n,4);
const a=await join(paid,0),b=await join(paid,1);assert.equal(a.requires_payment,true);assert.equal(b.requires_payment,true);assert.equal(await count(paid),0);
const confirm=async ref=>(await one("select confirm_strongest_team_payment_atomic($1,'fixture-txn',null) result",[ref])).result;
assert.equal((await confirm(a.order_reference)).success,true);assert.equal((await confirm(b.order_reference)).error,'EVENT_FULL_REFUND_NEEDED');assert.equal(await count(paid),1);
console.log(JSON.stringify({limits:[2,6],lastSeat:'next free team rejected',confirmedCount:await count(big),rankXp:xp.map(r=>Number(r.xp_awarded)),capacityReduction:'rejected below confirmed',paidExistingGap:'two pending attempts, one confirmation, another requires refund',realPayments:0,hostedWrites:0},null,2));
} catch(e){console.error(e.message,e.code,e.detail,e.where,e.stack?.split('\n').slice(-3));process.exitCode=1;} finally{await db.close();}
