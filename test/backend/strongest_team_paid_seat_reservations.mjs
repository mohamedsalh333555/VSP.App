// npm install --no-save @electric-sql/pglite@0.6.1
// node test/backend/strongest_team_paid_seat_reservations.mjs
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict'; import {PGlite} from '@electric-sql/pglite';
const db=new PGlite();
try {
await db.exec(`
CREATE SCHEMA auth;
CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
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
await db.exec(readFileSync(new URL('../../supabase/migrations/20261206011000_strongest_team_paid_seat_reservations.sql',import.meta.url),'utf8'));
const paid=id(1), free=id(2), ttl=id(3), abandoned=id(4), cancelled=id(5);
for(const [e,max,fee] of [[paid,2,50],[free,1,0],[ttl,1,50],[abandoned,1,50],[cancelled,1,50]]) {
  await db.query("insert into strongest_team_events(id,season_id,max_teams,required_players,status,entry_fee_egp) values($1,$2,$3,5,'registration_open',$4)",[e,id(99),max,fee]);
}
for(let t=0;t<8;t++){
  const players=Array.from({length:5},(_,i)=>id(1000+t*10+i));
  await db.query('insert into teams values($1,$2)',[id(100+t),players[0]]);
  for(const v of players)await db.query('insert into team_members values($1,$2)',[id(100+t),v]);
}
const captain=t=>id(1000+t*10);
const roster=t=>Array.from({length:5},(_,i)=>id(1000+t*10+i));
const join=(e,t,players=roster(t))=>db.transaction(async tx=>{
  await tx.query("select set_config('fixture.uid',$1,true)",[captain(t)]);
  return (await tx.query('select join_strongest_team_event_atomic($1,$2,$3,$4) res',[e,id(100+t),players,captain(t)])).rows[0].res;
});
const step=async (r,action,by=null,gross=null,provider=null,txn=null)=>(await one(
  'select transition_strongest_paid_seat($1,$2,$3,$4,$5,$6) r',[r,action,by,gross,provider,txn])).r;
const legacy=async(ref,txn,provider)=>(await one('select confirm_strongest_team_payment_atomic($1,$2,$3) r',[ref,txn,provider])).r;
const occupied=async e=>(await one('select strongest_team_seats_in_use($1) n',[e])).n;
const confirmed=async e=>(await one('select confirmed_team_count(v) n from strongest_team_events v where id=$1',[e])).n;
const state=async o=>(await one('select state from strongest_paid_seat_reservations where order_id=$1',[o])).state;

assert.equal((await join(paid,0)).error,'STRONGEST_TEAM_PAID_CHECKOUT_UNAVAILABLE');
assert.equal((await join(free,0)).requires_payment,false);
assert.equal(await confirmed(free),1);
assert.equal(await occupied(paid),0);
assert.equal((await one("select has_function_privilege('authenticated','transition_strongest_paid_seat(text,text,uuid,int,text,text)','execute') allowed")).allowed,false);
assert.equal((await one("select has_function_privilege('service_role','transition_strongest_paid_seat(text,text,uuid,int,text,text)','execute') allowed")).allowed,true);
assert.equal((await one("select has_table_privilege('service_role','strongest_paid_checkout_gate','update') allowed")).allowed,false);
assert.equal((await one("select has_table_privilege('authenticated','strongest_payment_reconciliation','select') allowed")).allowed,false);

await db.exec('update strongest_paid_checkout_gate set enabled=true'); // fixture superuser only
await db.query("insert into strongest_team_orders(order_reference,event_id,team_id,captain_user_id,selected_player_ids,goalkeeper_user_id,amount) values('STRONGEST_LEGACY',$1,$2,$3,$4,$3,50)",[paid,id(107),captain(7),roster(7)]);
const a=await join(paid,0), b=await join(paid,1);
assert.equal(a.requires_payment,true);
assert.equal(b.requires_payment,true);
assert.equal((await join(paid,0)).order_reference,a.order_reference);
assert.equal((await join(paid,0,roster(0).reverse())).error,'EXISTING_RESERVATION_CONFLICT');
assert.equal((await join(paid,2)).error,'EVENT_FULL');
assert.equal(await occupied(paid),2);
assert.equal(await confirmed(paid),0);
await assert.rejects(db.query('update strongest_team_events set max_teams=1 where id=$1',[paid]),e=>e.code==='23514');
await db.query('update strongest_team_events set entry_fee_egp=0 where id=$1',[paid]);
assert.equal((await join(paid,2)).error,'EVENT_FULL'); // free join counts still-active paid holds
assert.equal((await legacy('STRONGEST_LEGACY','legacy-txn','legacy-pid')).error,'EVENT_FULL_REFUND_NEEDED');
assert.equal((await legacy(a.order_reference,'unexpected','unknown')).error,'NEW_RESERVATION_REQUIRES_VERIFIED_CALLBACK');

assert.equal((await step(a.order_reference,'claim_dispatch',captain(3),5500)).error,'DISPATCH_NOT_ALLOWED');
assert.equal((await step(a.order_reference,'claim_dispatch',captain(0),4999)).error,'DISPATCH_NOT_ALLOWED');
assert.equal((await step(a.order_reference,'claim_dispatch',captain(0),5500)).dispatch,true);
assert.equal((await step(a.order_reference,'claim_dispatch',captain(0),5500)).error,'DISPATCH_ALREADY_CLAIMED');
assert.equal((await step(a.order_reference,'settle_capture',null,5500,'provider-order-a','txn-a')).reconciliation_required,true);
assert.equal(await state(a.order_id),'needs_review'); // callback before local association
assert.equal((await step(a.order_reference,'associate_provider',null,null,'provider-order-a')).state,'provider_pending');
assert.equal((await step(a.order_reference,'associate_provider',null,null,'provider-order-a')).replayed,true);
assert.equal((await step(a.order_reference,'settle_capture',null,5499,'provider-order-a','txn-a')).success,false);
assert.equal(await confirmed(paid),0);
await db.query("update strongest_team_events set status='registration_closed' where id=$1",[paid]);
assert.equal((await step(a.order_reference,'settle_capture',null,5500,'provider-order-a','txn-a')).state,'confirmed');
assert.equal((await step(a.order_reference,'settle_capture',null,5500,'provider-order-a','txn-a')).replayed,true);
assert.equal((await step(a.order_reference,'settle_capture',null,5500,'provider-order-a','txn-a-extra')).reconciliation_required,true);
assert.equal(await confirmed(paid),1);
assert.equal(await occupied(paid),2); // one confirmed and one held, not three
assert.equal(await state(a.order_id),'confirmed');

const unknown=await join(ttl,3);
assert.equal((await step(unknown.order_reference,'claim_dispatch',captain(3),5600)).success,true);
await db.query("update strongest_paid_seat_reservations set created_at=now()-interval '30 days' where order_id=$1",[unknown.order_id]);
assert.equal((await step(unknown.order_reference,'record_uncertain')).reconciliation_required,true);
assert.equal((await step(unknown.order_reference,'abandon_unsent')).error,'PROVIDER_STATUS_UNRESOLVED');
assert.equal((await join(ttl,4)).error,'EVENT_FULL');
assert.equal((await step(unknown.order_reference,'associate_provider',null,null,'provider-order-a')).error,'PROVIDER_ORDER_ALREADY_ASSOCIATED');
assert.equal((await step(unknown.order_reference,'associate_provider',null,null,'provider-order-unknown')).success,true);
assert.equal((await step(unknown.order_reference,'settle_capture',null,5600,'provider-order-unknown','txn-a')).error,'CAPTURE_TRANSACTION_ALREADY_RECORDED');
assert.equal(await occupied(ttl),1);
assert.equal(await confirmed(ttl),0);

const unsent=await join(abandoned,4);
assert.equal((await step(unsent.order_reference,'abandon_unsent')).state,'abandoned_unsent');
assert.equal((await step(unsent.order_reference,'claim_dispatch',captain(4),5500)).error,'DISPATCH_ALREADY_CLAIMED');
assert.equal((await join(abandoned,5)).success,true);

const x=await join(cancelled,6);
assert.equal((await step(x.order_reference,'claim_dispatch',captain(6),5700)).success,true);
assert.equal((await step(x.order_reference,'associate_provider',null,null,'provider-order-x')).success,true);
await db.query("update strongest_team_events set status='cancelled' where id=$1",[cancelled]);
for(let i=0;i<2;i++)assert.equal((await step(x.order_reference,'settle_capture',null,5700,'provider-order-x','txn-x')).error,'CAPTURE_REQUIRES_NO_SEAT_RECONCILIATION');
assert.equal((await one("select count(*)::int n from strongest_payment_reconciliation where provider_txn_id='txn-x'")).n,1);
assert.equal(await confirmed(cancelled),0);
assert.equal(await occupied(cancelled),1);
assert.equal((await one('select payment_status from strongest_team_orders where id=$1',[x.order_id])).payment_status,'pending');

// The adapter matches the provider order covered by HMAC. Unsigned hints
// can identify needing reconciliation, but never authorize a reference.
await db.exec(readFileSync(new URL('../../supabase/migrations/20261206012000_strongest_paid_provider_mapping.sql',import.meta.url),'utf8'));
assert.equal((await one("select has_function_privilege('authenticated','resolve_strongest_paid_callback(text,text)','execute') allowed")).allowed,false);
assert.equal((await one("select has_function_privilege('service_role','resolve_strongest_paid_callback(text,text)','execute') allowed")).allowed,true);
const lookup=async (provider,hint)=> (await one('select resolve_strongest_paid_callback($1,$2) r',[provider,hint])).r;
assert.equal((await lookup('41001',b.order_reference)).kind,'reservation_unbound');
assert.equal((await lookup('41001','STRONGEST_LEGACY')).kind,'legacy_unbound');
assert.deepEqual(await lookup('41002','STRONGEST_UNKNOWN'),{kind:'none'});
assert.equal((await step(b.order_reference,'claim_dispatch',captain(1),5500)).error,'DISPATCH_NOT_ALLOWED');
await db.query("update strongest_team_events set status='registration_open' where id=$1",[paid]);
assert.equal((await step(b.order_reference,'claim_dispatch',captain(1),5500)).dispatch,true);
assert.equal((await step(b.order_reference,'associate_provider',null,null,'41001')).state,'provider_pending');
assert.deepEqual(await lookup('41001','STRONGEST_LEGACY'),{kind:'reservation',reference:b.order_reference});
assert.deepEqual(await lookup('41001',null),{kind:'reservation',reference:b.order_reference});
await db.exec("update strongest_team_orders set paymob_order_id='41002' where order_reference='STRONGEST_LEGACY'");
assert.deepEqual(await lookup('41002',b.order_reference),{kind:'legacy',reference:'STRONGEST_LEGACY'});
assert.deepEqual(await lookup('41001x',b.order_reference),{kind:'none'});
console.log(JSON.stringify({defaultPaidGate:'closed', freeCheckout:'unchanged',
  reservation:'one current order per team, locked inventory', providerCalls:0, hostedWrites:0,
  replay:'same transaction one confirmed participant', oldCapture:'durable review if no seat',
  unknown:'seat retained without automatic expiry', cancelled:'capture recorded, not booked',
  audit:'same evidence deduplicated'},null,2));
} catch(e){console.error(e.message,e.code,e.detail,e.where,e.stack?.split('\n').slice(-3));process.exitCode=1;} finally{await db.close();}
