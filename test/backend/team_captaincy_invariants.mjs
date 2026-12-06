import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
const native = Boolean(process.env.VSP_LOCAL_TEAM_POLICY_DATABASE);
const here = new URL('../../', import.meta.url);
const migration = await readFile(new URL('supabase/migrations/20261206013000_team_captaincy_membership_invariants.sql', here), 'utf8');
const users = 'abcdefghijklmnopqrstuv'.split('').map((_, i) => '00000000-0000-4000-8000-' + (i+1).toString().padStart(12,'0'));
const [a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,s,t] = users;
const role = id => ["select set_config('request.jwt.claim.sub',$1,false)", [id]];
const setup = `
CREATE SCHEMA auth;
CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
  $$SELECT NULLIF(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
CREATE TABLE public.users(id uuid PRIMARY KEY, role text DEFAULT 'player', governorate text DEFAULT 'Aswan',
                          is_blocked boolean DEFAULT false, name text DEFAULT 'Test', phone text, profile_image_url text);
CREATE TABLE public.teams(
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY, name text UNIQUE, bio text,
  captain_id uuid NOT NULL REFERENCES public.users ON DELETE CASCADE,
  logo_url text, primary_color text, secondary_color text, governorate text, preferred_formation text,
  elo_rating integer, points integer, wins integer, draws integer, losses integer, matches_played integer,
  current_winning_streak integer, championships_won integer, is_active boolean, is_blocked boolean, is_verified boolean,
  lifetime_xp numeric, current_season_xp numeric, current_shield text, highest_historical_shield text,
  previous_season_shield text, immortal_count integer, captain_name text, captain_phone text, captain_image_url text, updated_at timestamptz
);
CREATE TABLE public.team_members(
  team_id uuid REFERENCES public.teams ON DELETE CASCADE, user_id uuid REFERENCES public.users ON DELETE CASCADE,
  PRIMARY KEY(team_id,user_id)
);
CREATE TABLE public.bookings(status text, player_team_id uuid, opponent_team_id uuid, end_time timestamptz);
CREATE TABLE public.championships(status text, joined_teams text[]);
CREATE TABLE public.notifications(user_id uuid, title text, body text, type text, created_at timestamptz);
`;
let db, one, two, observer;
if (native) {
  const source = new URL(process.env.VSP_LOCAL_TEAM_POLICY_DATABASE);
  assert.equal(source.protocol, 'postgres:');
  assert.equal(source.hostname, '127.0.0.1');
  assert.equal(source.pathname, '/vsp_team_policy_fixture');
  assert.equal(source.username,'postgres');
  const {Client} = await import(process.env.VSP_TEAM_TEST_PG_PATH);
  const make = async () => { const c = new Client({connectionString:source.toString()}); await c.connect(); await c.query("SET statement_timeout = '12s'"); return c; };
  db = await make(); one=await make(); two=await make(); observer=await make();
  const fixture = await db.query("select current_database() as db, to_regclass('public.teams') as teams, current_setting('server_version') as version");
  assert.equal(fixture.rows[0].db,'vsp_team_policy_fixture'); assert.equal(fixture.rows[0].teams,null); console.log('PostgreSQL '+fixture.rows[0].version);
} else {
  const {PGlite} = await import(process.env.VSP_TEAM_TEST_PGLITE_PATH);
  const instance = new PGlite();
  db = { query: async (q, p) => p ? instance.query(q,p) : instance.exec(q).then(r=>r.at(-1)), end:()=>instance.close() };
}
const person = (id,client=db) => client.query(...role(id));
const val = async (q,params,client=db) => (await client.query(q,params)).rows[0].out;
const create = (name,players,client=db) => val('SELECT public.create_team_atomic($1::jsonb,$2::uuid[]) AS out',[JSON.stringify({name}),players],client);
const join = (id,player,client=db) => val('SELECT public.add_team_member_atomic($1,$2) AS out',[id,player],client);
const transfer = (id,replacement,client=db) => val('SELECT public.transfer_team_captaincy_atomic($1,$2) AS out',[id,replacement],client);
const check = (result, error) => assert.deepEqual(result,error?{success:false,error}:{success:true});
const createOk = async (name,player) => {await person(player);const v=await create(name,[player]); assert.equal(v.success,true,JSON.stringify(v));return v.team_id;};

try {
  await db.query(setup);
  await db.query('INSERT INTO public.users (id) SELECT x FROM unnest($1::uuid[]) x',[users]);
  // Demonstrate the previous type mismatch using the catalogue-exact text[].
  await assert.rejects(db.query("SELECT coalesce(joined_teams,ARRAY[]::uuid[]) FROM public.championships"), /COALESCE.*uuid.*text|COALESCE.*text.*uuid/i);
  // Prove fail-closed and unchanged by an inconsistent older record.
  const legacy=(await db.query("INSERT INTO public.teams(name,captain_id) VALUES('Legacy',$1) RETURNING id",[a])).rows[0].id;
  await assert.rejects(db.query(migration), /TEAM_POLICY_EXISTING_CONFLICT/);
  await db.query('ROLLBACK');
  assert.equal(Number(await val('SELECT count(*) AS out FROM public.teams WHERE id=$1',[legacy])),1);
  await db.query('DELETE FROM public.teams WHERE id=$1',[legacy]);
  await db.query(migration);
  assert.equal(await val("SELECT has_function_privilege('authenticated','public.vsp_lock_team_policy_players(uuid[])','EXECUTE') AS out",[]),false);
  // Create own, reject second; two others allowed; the third other team fails.
  const A=await createOk('A',a), B=await createOk('B',b), C=await createOk('C',c), D=await createOk('D',d);
  await person(a); check(await create('A duplicate captain',[a]),'TEAM_CAPTAIN_LIMIT_REACHED');
  await person(b); check(await join(B,a)); assert.equal((await join(B,a)).already_member,true);
  await person(c); check(await join(C,a));
  await person(d); assert.equal((await join(D,a)).success,false);
  await person(a); check(await join(A,b)); check(await join(A,e));
  check(await transfer(A,b),'TEAM_CAPTAIN_LIMIT_REACHED');
  check(await transfer(A,e),'TEAM_TRANSFER_PREVIOUS_CAPTAIN_JOIN_LIMIT');
  await db.query('DELETE FROM public.team_members WHERE team_id=$1 AND user_id=$2',[C,a]);
  await db.query("INSERT INTO public.championships VALUES ('open',ARRAY[$1::text])",[A]);
  assert.equal((await transfer(A,e)).error,'active_match_or_tournament_error');
  await db.query('DELETE FROM public.championships',[]);
  assert.equal((await transfer(A,e)).success,true);
  assert.equal(await val('SELECT captain_id AS out FROM public.teams WHERE id=$1',[A]),e);
  assert.equal(Number(await val('SELECT count(*) AS out FROM public.team_members WHERE user_id=$1',[a])),2);
  await person(a); check(await join(A,f),'Unauthorized');
  const A2=await createOk('Former captain can create one team again',a);
  assert.notEqual(A2,A);
  // User without a captaincy still gets two other teams, not a third.
  await person(c); check(await join(C,f));
  await person(d); check(await join(D,f));
  await person(b); check(await join(B,f),'TEAM_JOIN_LIMIT_REACHED');
  // Direct update is guarded; the deferred FK blocks detaching the captain.
  await assert.rejects(db.query('UPDATE public.team_members SET user_id=$1 WHERE team_id=$2 AND user_id=$3',[f,A,b]),/TEAM_JOIN_LIMIT_REACHED/);
  await db.query('BEGIN');
  await db.query('DELETE FROM public.team_members WHERE team_id=$1 AND user_id=$2',[A,e]);
  await assert.rejects(db.query('SET CONSTRAINTS ALL IMMEDIATE',[]),/team_captain_must_be_member/);
  await db.query('ROLLBACK');
  await db.query('DELETE FROM public.users WHERE id=$1',[e]);
  assert.equal(Number(await val('SELECT count(*) AS out FROM public.teams WHERE id=$1',[A])),0);
  console.log('PASS create/join/transfer semantics, former captain, real text[] active guard, denial and cascades');
  if (native) {
    const oneSession=await val('SELECT pg_backend_pid() AS out',[],one), twoSession=await val('SELECT pg_backend_pid() AS out',[],two);
    assert.notEqual(oneSession,twoSession);
    async function race(label, actor1, actor2, first, second, verify) {
      await person(actor1,one); await person(actor2,two); await one.query('BEGIN');
      let contender;
      try {
        const committed = await first(one);
        assert.equal(committed.success,true,JSON.stringify(committed));
        contender=second(two);
        let locked=false;
        for(let attempt=0;attempt<125;attempt++){
          locked = Boolean(await val('SELECT $1::int=ANY(pg_blocking_pids($2::int)) AS out',[oneSession,twoSession],observer));
          if(locked)break;
          await new Promise(r=>setTimeout(r,25));
        }
        assert.equal(locked,true,'second session was not visible waiting on an actual lock');
        await one.query('COMMIT');
        await verify(await contender);
        console.log('PASS native race: '+label);
      } finally { await one.query('ROLLBACK').catch(()=>{}); if(contender) await contender.catch(()=>{}); }
    }
    await race('create same captain in two separate sessions',g,g,x=>create('G winner',[g],x),x=>create('G loser',[g],x),
      x=>check(x,'TEAM_CAPTAIN_LIMIT_REACHED'));
    const H=await createOk('H',h), I=await createOk('I',i), J=await createOk('J',j);
    await person(h); check(await join(H,k));
    await race('simultaneous second and third joined teams',i,j,x=>join(I,k,x),x=>join(J,k,x),
      x=>check(x,'TEAM_JOIN_LIMIT_REACHED'));
    const L=await createOk('L',l), M=await createOk('M',m);
    await person(l); check(await join(L,n)); await person(m); check(await join(M,n));
    await race('two teams try transferring captaincy to same player',l,m,x=>transfer(L,n,x),x=>transfer(M,n,x),
      x=>check(x,'TEAM_CAPTAIN_LIMIT_REACHED'));
    const O=await createOk('O',o), P=await createOk('P',p), Q=await createOk('Q',q);
    await person(o); check(await join(O,s)); await person(p); check(await join(P,o));
    await race('join versus captain transfer cannot leave three joined teams',q,o,x=>join(Q,o,x),x=>transfer(O,s,x),
      x=>check(x,'TEAM_TRANSFER_PREVIOUS_CAPTAIN_JOIN_LIMIT'));
  }
} finally {
  for(const connection of [one,two,observer,db]) if(connection) await connection.end();
}
