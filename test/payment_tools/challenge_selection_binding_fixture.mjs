import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';

const database = new PGlite();
const ids = {
  a: 'a08f7a83-0000-4000-8000-000000000001',
  b: 'a08f7a83-0000-4000-8000-000000000002',
  my: 'b08f7a83-0000-4000-8000-000000000001',
  second: 'b08f7a83-0000-4000-8000-000000000002',
  opponent: 'b08f7a83-0000-4000-8000-000000000003',
  otherOpponent: 'b08f7a83-0000-4000-8000-000000000004',
  stadium: 'c08f7a83-0000-4000-8000-000000000001',
};
await database.exec(`
  create schema auth;
  create role anon;
  create role authenticated;
  create function auth.uid() returns uuid language sql as $$
    select nullif(current_setting('fixture.uid',true),'')::uuid
  $$;
  create table public.teams(id uuid primary key,captain_id uuid not null);
  insert into public.teams values
    ('${ids.my}','${ids.a}'), ('${ids.second}','${ids.a}'),
    ('${ids.opponent}','${ids.b}'), ('${ids.otherOpponent}','${ids.b}');
  create table public.bookings(
    id uuid primary key default gen_random_uuid(), stadium_id uuid,
    user_id uuid, booking_type text, start_time timestamptz, end_time timestamptz,
    player_team_id uuid, opponent_team_id uuid, idempotency_key text unique
  );
  create table public.fixture_code_uses(id bigint generated always as identity, idempotency_key text);
  create function public.create_challenge_booking_atomic(
      text,text,timestamptz,timestamptz,text,boolean,text
  ) returns jsonb language plpgsql as $$
  declare existing uuid; created uuid;
  begin
    if $1='expired' then
      return jsonb_build_object('success',false,'error','CODE_EXPIRED');
    end if;
    select id into existing from public.bookings where idempotency_key=$7;
    if existing is not null then
      return jsonb_build_object('success',true,'booking_id',existing,'idempotent',true);
    end if;
    insert into public.bookings(stadium_id,user_id,booking_type,start_time,end_time,player_team_id,opponent_team_id,idempotency_key)
    values ($2::uuid,auth.uid(),'challenge',$3,$4,'${ids.my}',
      case when $1='other-opponent' then '${ids.otherOpponent}'::uuid else '${ids.opponent}'::uuid end,$7)
    returning id into created;
    insert into public.fixture_code_uses(idempotency_key) values ($7);
    if $1='malformed' then return jsonb_build_object('success',true,'booking_id','not-a-uuid'); end if;
    return jsonb_build_object('success',true,'booking_id',created);
  end;
  $$;
`);
try {
  const ddl=await readFile(new URL('../../supabase/migrations/20261216161200_bind_challenge_booking_selection.sql',import.meta.url),'utf8');
  await database.exec(ddl);
  const call=async ({actor=ids.a, team=ids.my, opponent=ids.opponent, key='first', code='valid', open='2027-03-10T10:00:00Z'}={})=>{
    await database.query("select set_config('fixture.uid',$1,false)",[actor??'']);
    const got=await database.query(
      'select public.create_bound_challenge_booking_atomic($1,$2,$3,$4,$5,$6,$7,$8,$9) result',
      [code,ids.stadium,open,'2027-03-10T11:00:00Z','paymob',false,key,team,opponent]);
    return got.rows[0].result;
  };
  const counts=async()=> (await database.query("select (select count(*)::int from bookings) bookings,(select count(*)::int from fixture_code_uses) code_uses")).rows[0];
  const app=await database.query("select has_function_privilege('anon','public.create_bound_challenge_booking_atomic(text,text,timestamptz,timestamptz,text,boolean,text,uuid,uuid)','EXECUTE') anon_allowed,has_function_privilege('authenticated','public.create_bound_challenge_booking_atomic(text,text,timestamptz,timestamptz,text,boolean,text,uuid,uuid)','EXECUTE') auth_allowed");
  assert.deepEqual(app.rows[0], { anon_allowed:false,auth_allowed:true });
  assert.equal((await call({actor:null})).error,'AUTH_REQUIRED');
  assert.equal((await call({actor:ids.b})).error,'CALLER_NOT_A_CAPTAIN');
  assert.equal((await call({key:'',team:null})).error,'CHALLENGE_SELECTION_CHANGED');
  assert.equal((await call({code:'expired'})).error,'CODE_EXPIRED');
  assert.deepEqual(await counts(),{bookings:0,code_uses:0});
  assert.equal((await call({team:ids.second})).error,'CHALLENGE_SELECTION_CHANGED');
  assert.equal((await call({code:'other-opponent'})).error,'CHALLENGE_SELECTION_CHANGED');
  assert.equal((await call({code:'malformed'})).error,'CHALLENGE_SELECTION_CHANGED');
  assert.deepEqual(await counts(),{bookings:0,code_uses:0});
  const created=await call();
  assert.equal(created.success,true);
  const replay=await call();
  assert.equal(replay.booking_id,created.booking_id); assert.equal(replay.idempotent,true);
  assert.equal((await call({opponent:ids.otherOpponent})).error,'CHALLENGE_SELECTION_CHANGED');
  assert.equal((await call({open:'2027-03-10T10:30:00Z'})).error,'CHALLENGE_SELECTION_CHANGED');
  assert.deepEqual(await counts(),{bookings:1,code_uses:1});
  console.log('Challenge selection fixture passed: role gates, expired code, wrong own team, opponent/receipt rollback, exact replay, conflicting replay, and isolated state.');
} finally {
  await database.close();
}
