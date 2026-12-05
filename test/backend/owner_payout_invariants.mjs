// Run on a disposable machine: npm install --no-save @electric-sql/pglite@0.6.1
// Then node test/backend/owner_payout_invariants.mjs. Never opens a network/database connection.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { PGlite } from '@electric-sql/pglite';

const db = new PGlite();
const migration = new URL('../../supabase/migrations/20261205010000_owner_payout_invariants.sql', import.meta.url);
const fn = 'public.admin_record_payout_settlement_atomic';
try {
  await db.exec(`
    CREATE SCHEMA auth;
    CREATE ROLE authenticated;
    CREATE ROLE anon;
    CREATE ROLE service_role;
    CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
      'SELECT nullif(current_setting(''fixture.uid'',true),'''')::uuid';
    CREATE FUNCTION auth.role() RETURNS text LANGUAGE sql STABLE AS
      'SELECT current_setting(''fixture.role'',true)';
    CREATE FUNCTION auth.jwt() RETURNS jsonb LANGUAGE sql STABLE AS
      'SELECT jsonb_build_object(''role'',current_setting(''fixture.role'',true))';
    GRANT USAGE ON SCHEMA auth TO authenticated,anon,service_role;

    CREATE TABLE users(id uuid PRIMARY KEY, role text, name text, phone text,
      p2p_instapay text, p2p_vodafone text, p2p_bank text, is_blocked boolean);
    CREATE TABLE bookings(id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
      owner_id uuid, total_price numeric, platform_fee numeric, payment_source text,
      payment_method text, is_paid boolean, payment_status text, status text,
      booking_type text, end_time timestamptz);
    CREATE TABLE payout_settlements(id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
      owner_id uuid, amount numeric CHECK (amount > 0), method text, destination text,
      status text, admin_notes text, created_at timestamptz, updated_at timestamptz);
    CREATE TABLE transactions(id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
      user_id uuid, amount numeric, type text, status text, payment_method text,
      reference_number text, description text, metadata jsonb, created_at timestamptz, updated_at timestamptz);
    CREATE TABLE notifications(id uuid DEFAULT gen_random_uuid() PRIMARY KEY, user_id uuid,
      title text, body text, type text, is_read boolean, created_at timestamptz);

    -- Local substitutes intentionally do not claim to reproduce full Supabase authorization
    -- or earnings rules. The migration is the exact executable code under test.
    CREATE FUNCTION public.is_admin_or_cofounder(p_actor uuid) RETURNS boolean
    LANGUAGE sql STABLE AS $$
      SELECT EXISTS (SELECT 1 FROM users WHERE id=p_actor AND role='admin' AND NOT coalesce(is_blocked,false))
    $$;
    CREATE FUNCTION public.require_active_admin_actor() RETURNS void LANGUAGE plpgsql AS $$
      BEGIN
        IF auth.role() <> 'service_role' AND NOT is_admin_or_cofounder(auth.uid()) THEN
          RAISE EXCEPTION 'ADMIN_ACCESS_REQUIRED' USING ERRCODE='42501';
        END IF;
      END
    $$;
    CREATE FUNCTION public.get_owner_financial_summary(p_owner_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER AS $$
      WITH revenue AS (
        SELECT coalesce(sum(total_price*0.95),0) AS earned FROM bookings
        WHERE owner_id=p_owner_id AND status='completed' AND is_paid
      ), payouts AS (
        SELECT coalesce(sum(amount) FILTER (WHERE status='completed'),0) AS withdrawn,
          coalesce(sum(amount) FILTER (WHERE status IN ('pending','approved')),0) AS pending
        FROM payout_settlements WHERE owner_id=p_owner_id
      )
      SELECT jsonb_build_object('success',true,'realized_online_revenue',earned,
        'total_withdrawn',withdrawn,'pending_payouts',pending,
        'available_balance',greatest(0,earned-withdrawn-pending)) FROM revenue,payouts
    $$;
  `);
  await db.exec(readFileSync(migration, 'utf8'));
  await db.exec('REVOKE EXECUTE ON FUNCTION '+fn+'(uuid,numeric,text,text) FROM PUBLIC,anon; GRANT EXECUTE ON FUNCTION '+fn+'(uuid,numeric,text,text) TO authenticated,service_role;');
const ids=[1,2,3,4,5,6].map(n=>'10000000-0000-4000-8000-00000000000'+n);
const [o,o2,o3,a,p,b]=ids;
async function one(sql,ps=[]){return (await db.query(sql,ps)).rows[0]}
async function auth(uid,role='authenticated'){await db.exec('RESET ROLE');await db.query("select set_config('fixture.uid',$1,false),set_config('fixture.role',$2,false)",[uid,role]);await db.exec('SET ROLE '+role);}
async function record(id,amount,ref){return (await one('select '+fn+'($1,$2,$3,$4) r',[id,amount,'instapay',ref])).r}
async function summary(id){return (await one('select get_owner_financial_summary($1) r',[id])).r}
for(const id of [o,o2,o3]){
 await db.query("insert into users(id,role,name,p2p_instapay,is_blocked) values ($1,'owner','Test Owner','fixture-wallet.invalid',false)",[id]);
 await db.query("insert into bookings(owner_id,total_price,platform_fee,payment_source,payment_method,is_paid,payment_status,status,booking_type,end_time) values ($1,100,5,'online','card',true,'paid','completed','personal',now()-interval '1 day')",[id]);
}
await db.query("insert into users(id,role,is_blocked) values ($1,'admin',false),($2,'player',false),($3,'admin',true)",[a,p,b]);

await auth('','anon');await assert.rejects(record(o,20,'anon-ref'),e=>e.code==='42501');
await auth(p);await assert.rejects(record(o,20,'player-ref'),e=>e.code==='42501');
await auth(b);await assert.rejects(record(o,20,'blocked-ref'),e=>e.code==='42501');
await assert.rejects(one("select request_owner_payout_settlement_atomic($1, 20,'instapay','') r",[o]),e=>e.code==='42501');
await auth(o3);await assert.rejects(one("select request_owner_payout_settlement_atomic($1, 20,'instapay','') r",[o]),e=>e.code==='42501');
await auth(a);assert.equal((await summary(o)).available_balance,95);
for(const amount of [0,.001,-1,'NaN','Infinity'])assert.equal((await record(o,amount,'bad-amount')).success,false);
assert.equal((await record(o,15,null)).error,'Transfer reference is required');
const first=await record(o,40,' fixture-order ');assert.ok(first.success,JSON.stringify(first));assert.equal((await summary(o)).available_balance,55);
const replay=await record(o,40,'fixture-order');assert.ok(replay.idempotent);assert.equal(replay.transaction_id,first.transaction_id);assert.equal(replay.settlement_id,first.settlement_id);
assert.equal((await record(o,41,'fixture-order')).success,false);
assert.equal((await record(o2,40,'fixture-order')).success,false);
const mismatch=(await one('select '+fn+'($1,$2,$3,$4) r',[o,40,'bank_transfer','fixture-order'])).r;assert.equal(mismatch.success,false);
assert.equal((await summary(o)).available_balance,55);
assert.equal((await record(o,55.01,'fixture-over-by-cent')).success,false);
assert.ok((await record(o,55,'fixture-remaining')).success);
assert.equal((await summary(o)).total_withdrawn,95);
assert.equal((await summary(o)).available_balance,0);
await auth(o3);
const request=async amount=>(await one("select request_owner_payout_settlement_atomic($1,$2,'instapay','') r",[o3,amount])).r;
assert.equal((await request(95.01)).success,false);
assert.equal((await request(.001)).success,false);
const rq=await request(95);assert.ok(rq.success,JSON.stringify(rq));assert.equal(rq.available_balance,0);
await auth(a);assert.equal((await record(o3,.01,'fixture-reservation')).success,false);
const approve=async id=>(await one("select approve_payout_settlement_atomic($1,'fixture') r",[id])).r;
const ap=await approve(rq.settlement_id);assert.ok(ap.success,JSON.stringify(ap));assert.ok((await approve(rq.settlement_id)).idempotent);
await db.exec('RESET ROLE');
const legacy=(await one("insert into payout_settlements(owner_id,amount,method,destination,status) values($1,95.01,'instapay','fixture','pending') returning id",[o2])).id;
await auth(a);const legacyOutcome=await approve(legacy);assert.equal(legacyOutcome.success,false);assert.equal(legacyOutcome.available_balance,95);
await db.exec('RESET ROLE');
assert.equal((await one("select status from payout_settlements where id=$1",[legacy])).status,'pending');
const ledger=(await one("select count(*)::int c from transactions where type='payout_disbursed' and status='completed'")).c;
assert.equal(ledger,3);
console.log(JSON.stringify({newReference:first.reference_number,exactReplaySameIds:true,mismatchRejections:['amount','owner','method'],missingReference:'rejected',strictCentChecks:['manual admin','owner request','legacy overdrawn pending approval'],remainingAfter40:55,fullOwnerBalanceDisbursed:95,ownerRequestApprovedExactly:95,replayedApproval:'single',ledgerRows:ledger,network:'not used',productionWrites:0},null,2));
} catch(e){console.error('FAILED',e.message,e.code,e.detail,e.where);process.exitCode=1} finally {await db.close()}
