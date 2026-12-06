import assert from 'node:assert/strict';
import { createHmac, webcrypto } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import { runInNewContext } from 'node:vm';
import { PGlite } from '@electric-sql/pglite';

const fixtureId='00000000-0000-4000-8000-000000000003';
const lateId='00000000-0000-4000-8000-000000000004';
const date=new Date().toISOString();
const mainRow={id:fixtureId,created_by_user_id:'fixture-player',user_id:'fixture-player',
  owner_id:'fixture-owner',status:'pending',total_price:100,deposit_amount:15,
  needs_deposit:false,payment_method:'paymob',payment_status:'unpaid',stadium_id:'synthetic-venue',
  stadium_name:'Fixture pitch',start_time:new Date(Date.now()+86400000).toISOString(),
  end_time:new Date(Date.now()+90000000).toISOString(),locked_until:new Date(Date.now()+600000).toISOString(),
  created_at:date};
const lateRow={...mainRow,id:lateId,status:'expired',paymob_order_id:'102',payment_status:'unpaid'};
const rows=new Map([[mainRow.id,mainRow],[lateRow.id,lateRow]]);
const fee={booking_vsp_rate:0.05,booking_paymob_local_rate:0.0265,booking_paymob_rate:0.08,
  booking_paymob_wallet_rate:0.0265,booking_paymob_fixed_fee:3,paymob_applies_to_electronic:true};
const db=new PGlite();
await db.exec(`
CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
CREATE SCHEMA auth;
CREATE FUNCTION auth.role() RETURNS text LANGUAGE sql AS $f$ SELECT 'service_role'::text $f$;
CREATE TABLE public.bookings(id uuid PRIMARY KEY,status text,paymob_order_id text,
 payment_status text, payment_reconcile_state text, refund_amount numeric,
 cancellation_reason text, cancelled_at timestamptz, updated_at timestamptz,
 created_by_user_id uuid, user_id uuid, payment_method text DEFAULT 'card');
CREATE TABLE public.transactions(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 booking_id uuid,user_id uuid,type text,status text,paymob_transaction_id text,reference_number text,
 amount numeric,gross_amount numeric,payment_method text DEFAULT 'card',metadata jsonb,
 description text,created_at timestamptz DEFAULT now(),updated_at timestamptz DEFAULT now());
INSERT INTO public.bookings (id,status,paymob_order_id)
 VALUES ('${lateId}','expired','102'), ('${fixtureId}','cancelled','101');
INSERT INTO public.transactions (booking_id,type,status,paymob_transaction_id,amount,gross_amount)
 VALUES ('${fixtureId}','payment','completed','201',100,110.65);
`);
const source = path => readFileSync(new URL('../../'+path, import.meta.url),'utf8');
await db.exec(source('supabase/migrations/20261206015500_booking_late_payment_review.sql'));

function query(table){
  let update=null,filters={};
  const q={select(){return q;},eq(k,v){filters[k]=v;return q;},neq(){return q;},lt(){return q;},
    gt(){return q;},limit(){return q;},or(){return q;},in(){return q;},
    insert(){return Promise.resolve({data:null,error:null});},update(o){update=o;return q;},
    async maybeSingle(){
      if(table==='users')return {data:{name:'Fixture Player',email:'player@example.invalid',phone:'01000000000',role:'player'},error:null};
      if(table==='bookings')return {data:rows.get(filters.id),error:null};
      if(table==='platform_fee_config')return {data:fee,error:null};
      throw Error('Unexpected single '+table);
    },then(resolve,reject){
      return Promise.resolve().then(()=>{
        if(table==='bookings'&&update)Object.assign(rows.get(filters.id),update);
        return {data:[],error:null};
      }).then(resolve,reject);
    }};
  return q;
}
const rpcCalls=[];
const client={auth:{getUser:async()=>({data:{user:{id:'fixture-player',email:'player@example.invalid'}}})},
  from:query,async rpc(name,args){
    rpcCalls.push([name,args]);
    if(name==='record_booking_payment_atomic'){
      assert.equal(args.p_booking_id,fixtureId);
      assert.equal(args.p_paymob_order_id,'101');
      assert.equal(args.p_principal_amount,100);
      assert.equal(args.p_gross_amount,110.65);
      assert.equal(args.p_is_deposit,false);
      mainRow.status='confirmed';mainRow.payment_status='paid';
      return {data:{success:true,is_final_payment:true,remaining_amount:0,principal_amount:100}};
    }
    if(name==='claim_booking_gateway_refund_atomic'){
      assert.equal(args.p_booking_id,fixtureId);
      return {data:{success:true,claimed:true,paymob_transaction_id:'201',refund_amount:100,refund_gross_amount:110.65}};
    }
    if(name==='record_booking_gateway_refund_atomic'){
      assert.equal(args.p_refund_amount,100);
      assert.equal(args.p_refund_txn_id,'301');
      assert.equal(args.p_booking_id,fixtureId);
      mainRow.status='cancelled';mainRow.payment_status='refunded';
      mainRow.refund_amount=args.p_refund_amount;
      mainRow.refund_transaction_id=args.p_refund_txn_id;
      return {data:{success:true}};
    }
    if(name==='record_late_booking_capture_for_review'){
      const sql=await db.query('SELECT public.record_late_booking_capture_for_review($1,$2,$3,$4,$5) AS value',
        [args.p_booking_id,args.p_order_id,args.p_payment_id,args.p_gross_cents,args.p_currency]);
      return {data:sql.rows[0].value};
    }
    throw Error('Unexpected RPC '+name);
  }};
const providerCalls=[];
const mockFetch=async (url,options)=>{
  const body=JSON.parse(options.body);
  providerCalls.push([new URL(url).pathname,body]);
  assert.equal(new URL(url).origin,'https://accept.paymob.com');
  switch(new URL(url).pathname){
    case '/v1/intention/': return Response.json({intention_order_id:101,client_secret:'fixture-unusable'});
    case '/api/auth/tokens': return Response.json({token:'fixture-unusable'});
    case '/api/acceptance/void_refund/refund': return Response.json({id:301,success:true,pending:false,is_refund:true});
    default: throw Error('Unexpected provider request; no network allowed');
  }
};
const env={PAYMOB_SECRET_KEY:'fixture-unusable',PAYMOB_PUBLIC_KEY:'fixture-unusable',
  PAYMOB_INTEGRATION_ID_CARD:'51',PAYMOB_INTEGRATION_ID_WALLET:'52',PAYMOB_API_KEY:'fixture-unusable',
  SUPABASE_URL:'https://isolated.invalid',SUPABASE_SERVICE_ROLE_KEY:'fixture-unusable',PAYMOB_HMAC_SECRET:'local-test-signature-key'};
function boot(path){
  const raw=source(path).replace(/^import\s+\{[\s\S]*?\}\s+from\s+"[^"]+";\s*$/gm,'');
  let handler;
  runInNewContext(stripTypeScriptTypes(raw,{mode:'transform'}),{
    serve(f){handler=f;},console:{log(){},warn(){},error(){}},Request,Response,Date,URL,URLSearchParams,
    TextEncoder,Uint8Array,crypto:webcrypto,fetch:mockFetch,Deno:{env:{get:k=>env[k]}},
    createClient:()=>client,strongestCardIntegration:()=>null,strongestCheckoutEnabled:()=>false,
    EDGE_PAID_GATE:'UNUSED_IN_REGULAR_BOOKINGS',PAUSED_CODE:'UNUSED_IN_REGULAR_BOOKINGS',
  },{timeout:1000});
  assert.equal(typeof handler,'function');
  return handler;
}
const checkout=boot('supabase/functions/create_paymob_intention/index.ts');
const webhook=boot('supabase/functions/paymob_webhook/index.ts');
const refund=boot('supabase/functions/process_paymob_refund/index.ts');
const post=(obj,path='fixture')=>new Request('https://isolated.invalid/'+path,{
  method:'POST',body:JSON.stringify(obj),
  headers:{Authorization:'Bearer synthetic-token','Content-Type':'application/json'},
});

function callbackRow(id,order,ref){
  return {id,amount_cents:11065,created_at:date,currency:'EGP',error_occured:false,has_parent_transaction:false,
    integration_id:51,is_3d_secure:true,is_auth:false,is_capture:false,is_refunded:false,
    is_standalone_payment:true,is_voided:false,order:{id:order,merchant_order_id:ref},owner:12,
    pending:false,source_data:{pan:'fixture',sub_type:'card',type:'card'},success:true};
}
// Signed with a synthetic test key only; Paymob and hosted Supabase are never contacted.
function callback(obj){
  const components=[obj.amount_cents,obj.created_at,obj.currency,obj.error_occured,
    obj.has_parent_transaction,obj.id,obj.integration_id,obj.is_3d_secure,obj.is_auth,obj.is_capture,
    obj.is_refunded,obj.is_standalone_payment,obj.is_voided,obj.order.id,obj.owner,obj.pending,
    obj.source_data.pan,obj.source_data.sub_type,obj.source_data.type,obj.success];
  const signature=createHmac('sha512',env.PAYMOB_HMAC_SECRET).update(components.join('')).digest('hex');
  return post({obj},'callback?hmac='+signature);
}

const intent=await checkout(post({booking_id:fixtureId}));
assert.equal(intent.status,200);
assert.equal((await intent.json()).total_amount,110.65);
assert.equal(mainRow.status,'pending');
assert.equal(mainRow.paymob_order_id,'101');
assert.equal(providerCalls[0][1].amount,11065);
assert.equal(providerCalls[0][1].special_reference,fixtureId);

const paid=callbackRow(201,101,fixtureId);
const confirmed=await webhook(callback(paid));
assert.equal(confirmed.status,200);
assert.equal((await confirmed.json()).type,'booking_payment');
assert.equal(mainRow.status,'confirmed');

const returned=await refund(post({booking_id:fixtureId}));
assert.equal(returned.status,200);
assert.equal((await returned.json()).refund_amount,100);
assert.equal(mainRow.refund_amount,100);
assert.equal(mainRow.refund_transaction_id,'301');
assert.equal(providerCalls[2][1].amount_cents,10000);

const afterRefundCount=providerCalls.length;
const replay=await webhook(callback(paid));
assert.equal((await replay.json()).status,'capture_already_recorded');
const late=callbackRow(202,102,lateId);
for(let i=0;i<2;i++){
  assert.equal((await (await webhook(callback(late))).json()).status,'late_capture_requires_review');
}
assert.equal(providerCalls.length,afterRefundCount,'Closed-booking replay must never call outbound refund');
assert.equal((await db.query('SELECT count(*)::int AS n FROM public.booking_late_gateway_payment_review')).rows[0].n,1);
assert.equal(lateRow.status,'expired');

assert.equal((await db.query(`SELECT public.record_late_booking_capture_for_review('${lateId}','102','202',11067,'EGP') AS value`)).rows[0].value.error,'capture_evidence_conflict');
assert.equal((await db.query(`SELECT public.record_late_booking_capture_for_review('${lateId}','103','203',11065,'EGP') AS value`)).rows[0].value.error,'unbound_closed_booking');
assert.equal((await db.query("SELECT has_function_privilege('authenticated','public.record_late_booking_capture_for_review(uuid,text,text,integer,text)','EXECUTE') AS open")).rows[0].open,false);
assert.equal((await db.query("SELECT has_table_privilege('authenticated','public.booking_late_gateway_payment_review','SELECT') AS open")).rows[0].open,false);
const firstClaim=(await db.query('SELECT public.claim_booking_gateway_refund_atomic($1,$2) AS value',[fixtureId,'fixture refund'])).rows[0].value;
assert.equal(firstClaim.claimed,true);
assert.equal(firstClaim.refund_amount,100);
await db.query("UPDATE public.transactions SET metadata=metadata || jsonb_build_object('refund_lease_expires_at','2000-01-01T00:00:00Z') WHERE booking_id=$1 AND type='refund'",[fixtureId]);
const repeatedClaim=(await db.query('SELECT public.claim_booking_gateway_refund_atomic($1,$2) AS value',[fixtureId,'retry unknown outcome'])).rows[0].value;
assert.equal(repeatedClaim.error,'refund_provider_state_unknown');
assert.equal((await db.query("SELECT count(*)::int AS n FROM public.transactions WHERE booking_id=$1 AND type='refund'",[fixtureId])).rows[0].n,1);
console.log('Booking loopback: intention -> signed confirmation -> refund evidence; closed booking replay and late capture hold pass (all external provider/ledger operations stubbed except durable queue SQL)');
await db.close();
