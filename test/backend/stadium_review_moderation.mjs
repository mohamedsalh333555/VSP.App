import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {PGlite} from '@electric-sql/pglite';
const db = new PGlite();
const id=n=>'01000000-0000-4000-8000-'+String(n).padStart(12,'0');
try {
await db.exec(`
CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
CREATE SCHEMA auth;
GRANT USAGE ON SCHEMA auth TO PUBLIC;
CREATE FUNCTION auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('fixture.uid',true),'')::uuid $$;
CREATE FUNCTION auth.jwt() returns jsonb language sql stable as $$ select jsonb_build_object('role',current_setting('fixture.role',true)) $$;
CREATE TABLE public.users(id uuid primary key,name text,profile_image_url text);
CREATE TABLE public.stadiums(id uuid primary key,owner_id uuid,rating numeric,reviews_count int,updated_at timestamptz);
CREATE TABLE public.bookings(id uuid primary key,stadium_id uuid,status text,created_by_user_id uuid,user_id uuid,joined_user_ids uuid[]);
CREATE TABLE public.booking_players(booking_id uuid,user_id uuid);
CREATE TABLE public.reviews(stadium_id uuid,user_id uuid,user_name text,user_image_url text,rating int,review_text text,created_at timestamptz,unique(stadium_id,user_id));
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
CREATE POLICY reviews_select_policy ON public.reviews FOR SELECT TO anon,authenticated USING(true);
GRANT SELECT ON public.reviews TO public,authenticated;
CREATE FUNCTION public.require_active_admin_actor() returns void language plpgsql as $$ BEGIN
IF auth.uid() IS DISTINCT FROM '${id(9)}'::uuid THEN RAISE EXCEPTION 'admin required' USING ERRCODE='42501'; END IF;
END $$;
`);
const query=async(sql,args=[])=>db.query(sql,args);
await query("insert into users values($1,'Fixture Booked',''),($2,'Fixture No Booking',''),($3,'Fixture Owner',''),($4,'Fixture Admin','')",[id(1),id(2),id(3),id(9)]);
await query("insert into stadiums values($1,$2,3,1,now())",[id(100),id(3)]);
await query("insert into reviews values($1,$2,'Fixture Booked','',3,'existing published',now())",[id(100),id(1)]);
await query("insert into bookings values($1,$2,'completed',$3,$3,null)",[id(200),id(100),id(1)]);
const as=(role,user,run)=>db.transaction(async tx=>{
await tx.exec('SET LOCAL ROLE '+role);
await tx.query("select set_config('fixture.uid',$1,true),set_config('fixture.role',$2,true)",[user??'',role]);
return run(tx);
});
const read=()=>as('anon',null,async tx=>(await tx.query('select rating,review_text from reviews')).rows);
const submit=(actor,target,content,rating=5)=>as('authenticated',actor,async tx=>(await tx.query("select submit_stadium_review_atomic($1,$2,$3,$4,'Untrusted Alias','') r",[id(100),target,rating,content])).rows[0].r);
const list=(actor)=>as('authenticated',actor,async tx=>(await tx.query("select id,status from admin_list_pending_stadium_reviews(50)")).rows);
const decide=(actor,sub,approved,note=null)=>as('authenticated',actor,async tx=>(await tx.query('select admin_moderate_stadium_review($1,$2,$3) r',[sub,approved,note])).rows[0].r);
const aggregate=async()=>(await query('select rating,reviews_count from stadiums')).rows.map(x=>[Number(x.rating),x.reviews_count]);

// A new unreviewed edit in the historical behavior immediately changed the public record.
await db.exec(readFileSync(new URL('./fixtures/legacy_stadium_review_fn.sql',import.meta.url),'utf8'));
assert.equal((await submit(id(1),id(1),'baseline unmoderated')).success,true);
assert.equal((await read())[0].review_text,'baseline unmoderated');
await query("update reviews set rating=3,review_text='existing published'");
await query('update stadiums set rating=3,reviews_count=1');

await db.exec(readFileSync(new URL('../../supabase/migrations/20261206020000_stage_stadium_review_moderation.sql',import.meta.url),'utf8'));
await db.exec(readFileSync(new URL('../../supabase/migrations/20261206021000_stadium_review_author_status.sql',import.meta.url),'utf8'));
const myStatus=(actor,venue=id(100),role='authenticated')=>as(role,actor,async tx=>
  (await tx.query("select public.get_my_stadium_review_status($1) r",[venue])).rows[0].r);
await assert.rejects(myStatus(null,id(100),'anon'),e=>e.code==='42501');
await assert.rejects(myStatus(null),e=>e.code==='42501');
await assert.rejects(myStatus(id(1),null),e=>e.code==='22023');
assert.deepEqual(await myStatus(id(1)),{review_status:'none'});
assert.deepEqual(await myStatus(id(1),id(999)),{review_status:'none'});
assert.deepEqual(await read(),[{rating:3,review_text:'existing published'}]);
assert.deepEqual(await aggregate(),[[3,1]]);
assert.equal((await submit(id(2),id(1),'third-party')).error,'UNAUTHORIZED');
assert.equal((await submit(id(2),id(2),'no booking')).error,'must_have_completed_booking');
assert.equal((await submit(id(3),id(3),'own stadium')).error,'cannot_review_own_stadium');
assert.notEqual((await submit(id(1),id(1),'null rating',null)).success,true);
const s1=await submit(id(1),id(1),'first pending edit');
assert.equal(s1.review_status,'pending');
assert.deepEqual(await myStatus(id(1)),{review_status:'pending'});
assert.deepEqual(await myStatus(id(2)),{review_status:'none'});
assert.deepEqual(await myStatus(id(9)),{review_status:'none'});
assert.deepEqual(await read(),[{rating:3,review_text:'existing published'}]);
assert.deepEqual(await aggregate(),[[3,1]]);
await assert.rejects(as('authenticated',id(1),tx=>tx.query('select id from stadium_review_submissions')),e=>e.code==='42501');
await assert.rejects(list(id(1)),e=>e.code==='42501');
await assert.rejects(decide(id(1),s1.submission_id,true),e=>e.code==='42501');
assert.equal((await list(id(9))).length,1);
const s2=await submit(id(1),id(1),'edited pending');
assert.notEqual(s1.submission_id,s2.submission_id);
assert.equal((await decide(id(9),s1.submission_id,true)).success,false);
assert.equal((await decide(id(9),s2.submission_id,false,'fixture rejection')).status,'rejected');
assert.deepEqual(await myStatus(id(1)),{review_status:'rejected'});
assert.deepEqual(await read(),[{rating:3,review_text:'existing published'}]);
assert.deepEqual(await aggregate(),[[3,1]]);
const s3=await submit(id(1),id(1),'approved replacement');
assert.deepEqual(await myStatus(id(1)),{review_status:'pending'});
assert.equal((await decide(id(9),s3.submission_id,true)).status,'approved');
assert.deepEqual(await myStatus(id(1)),{review_status:'approved'});
assert.deepEqual(await myStatus(id(2)),{review_status:'none'});
assert.equal((await decide(id(9),s3.submission_id,true)).error,'REVIEW_ALREADY_DECIDED');
assert.deepEqual(await read(),[{rating:5,review_text:'approved replacement'}]);
assert.deepEqual(await aggregate(),[[5,1]]);
assert.equal((await query('select user_name from reviews')).rows[0].user_name,'Fixture Booked');
console.log('Synthetic review compatibility: legacy visible; pending private/unrated; unauthorized decisions denied; stale and replay blocked; rejection retains existing review; approved replacement changes aggregate once');
} finally { await db.close(); }
