// Run only against a disposable PostgreSQL 17 fixture service started by CI.
// No Supabase client, payment provider, project credentials or remote host.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import pg from 'pg';

const root = new URL('../../', import.meta.url);
const portablePath = new URL('test/backend/owner_payout_invariants.mjs', root);
const migrationPath = new URL('supabase/migrations/20261205010000_owner_payout_invariants.sql', root);
const portable = readFileSync(portablePath, 'utf8');
const bootstrap = portable.match(/await db\.exec\(\x60([\s\S]*?)\x60\);/)?.[1];
assert.ok(bootstrap?.includes('CREATE TABLE payout_settlements'), 'Portable fixture schema not found');
assert.ok(bootstrap.includes('Local substitutes intentionally'), 'Expected isolated fixture');
const migration = readFileSync(migrationPath, 'utf8');

const port = Number(process.env.FIXTURE_PG_PORT);
assert.ok(Number.isInteger(port) && port >= 1024 && port <= 65535);
const config = {
  host: '127.0.0.1',
  port,
  database: 'fixture_owner_payout',
  user: 'fixture_admin',
  password: 'fixture_not_a_secret',
  ssl: false,
  connectionTimeoutMillis: 3000,
};
const [observer, a, b] = [1, 2, 3].map(() => new pg.Client(config));
const clients = [observer, a, b];
const id = n => '10000000-0000-4000-8000-' + String(n).padStart(12, '0');
const adminId = id(900);
const [o1, o2, o3, o4, o5, o6, o7] = [1, 2, 3, 4, 5, 6, 7].map(id);
const one = async (conn, sql, params = []) => (await conn.query(sql, params)).rows[0];
const totals = async owner => (await one(observer,
  "SELECT coalesce(sum(amount) FILTER (WHERE status='completed'),0)::float8 AS disbursed, "+
  "coalesce(sum(amount) FILTER (WHERE status='pending'),0)::float8 AS pending FROM payout_settlements WHERE owner_id=$1",
[owner]));
const txnCount = async ref => (await one(observer,
  "SELECT count(*)::int AS n FROM transactions WHERE reference_number=$1 AND status='completed'", [ref])).n;
async function actor(conn, uid) {
  await conn.query('RESET ROLE');
  await conn.query("SELECT set_config('fixture.uid',$1,false),set_config('fixture.role','authenticated',false)", [uid]);
  await conn.query('SET ROLE authenticated');
}
const record = async (conn, owner, amount, ref, method = 'instapay') => (await one(conn,
  'SELECT admin_record_payout_settlement_atomic($1,$2,$3,$4) AS x', [owner, amount, method, ref])).x;
const request = async (conn, owner, amount) => (await one(conn,
  "SELECT request_owner_payout_settlement_atomic($1,$2,'instapay','') AS x", [owner, amount])).x;
const approve = async (conn, settlement) => (await one(conn,
  "SELECT approve_payout_settlement_atomic($1,'native fixture') AS x", [settlement])).x;
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
const cases = [];
async function waitForLock() {
  for (let i = 0; i < 80; i++) {
    const state = await one(observer, "SELECT wait_event_type,pg_blocking_pids(pid) AS blockers FROM pg_stat_activity WHERE pid=$1", [b.processID]);
    if (state?.wait_event_type === 'Lock') {
      assert.ok(state.blockers.includes(a.processID), 'Observed lock must be blocked by independent session A');
      return;
    }
    await sleep(25);
  }
  assert.fail('No PostgreSQL lock wait seen for independent session B');
}
async function race(name, first, second) {
  await a.query('BEGIN');
  let waiting;
  try {
    const before = await first();
    assert.equal(before.success, true, 'Session A must succeed: ' + JSON.stringify(before));
    waiting = second().then(value => ({value}), error => ({error}));
    await waitForLock();
    await a.query('COMMIT');
    const after = await waiting;
    if (after.error) throw after.error;
    cases.push(name);
    return [before, after.value];
  } catch (e) {
    await a.query('ROLLBACK').catch(() => {});
    if (waiting) await waiting;
    throw e;
  }
}

try {
  await Promise.all(clients.map(conn => conn.connect()));
  const fixture = await one(observer, "SELECT current_database() AS db, current_user AS usr, inet_server_addr()::text AS addr");
  assert.equal(fixture.db, config.database);
  assert.equal(fixture.usr, config.user);
  // Refuse to bootstrap an occupied database, rather than drop/truncate anything.
  const count = await one(observer, "SELECT count(*)::int AS n FROM pg_tables WHERE schemaname='public'");
  assert.equal(count.n, 0, 'Not an empty local database');
  assert.notEqual(a.processID, b.processID);
  const version = (await one(observer, 'SHOW server_version')).server_version;
  assert.match(version, /^17\./);
  await Promise.all(clients.map(conn => conn.query("SET statement_timeout='8s'; SET lock_timeout='6s'; SET default_transaction_isolation='read committed'")));
  await observer.query(bootstrap);
  await observer.query(migration);
  await observer.query('REVOKE EXECUTE ON FUNCTION public.admin_record_payout_settlement_atomic(uuid,numeric,text,text) FROM PUBLIC,anon; GRANT EXECUTE ON FUNCTION public.admin_record_payout_settlement_atomic(uuid,numeric,text,text) TO authenticated,service_role;');
  await observer.query("INSERT INTO users(id,role,is_blocked) VALUES($1,'admin',false)", [adminId]);
  for (const o of [o1, o2, o3, o4, o5, o6, o7]) {
    await observer.query("INSERT INTO users(id,role,name,p2p_instapay,is_blocked) VALUES($1,'owner','Synthetic Owner','wallet.fixture.invalid',false)", [o]);
    await observer.query("INSERT INTO bookings(owner_id,total_price,platform_fee,payment_source,payment_method,is_paid,payment_status,status,booking_type,end_time) "+
      "VALUES($1,100,5,'online','card',true,'paid','completed','personal',now()-interval '1 day')", [o]);
  }

  await actor(a, adminId);
  await actor(b, adminId);
  const [first, replay] = await race('same reference + same owner replays exact IDs',
    () => record(a, o1, 40, 'same-1'), () => record(b, o1, 40, 'same-1'));
  assert.ok(replay.success && replay.idempotent);
  assert.equal(replay.transaction_id, first.transaction_id);
  assert.equal(replay.settlement_id, first.settlement_id);
  assert.equal(await txnCount('same-1'), 1);
  assert.deepEqual(await totals(o1), {disbursed: 40, pending: 0});

  const [, cross] = await race('same reference + different owner rejected',
    () => record(a, o2, 40, 'shared-2'), () => record(b, o3, 40, 'shared-2'));
  assert.equal(cross.success, false);
  assert.match(cross.error, /reference/);
  assert.equal(await txnCount('shared-2'), 1);
  assert.deepEqual(await totals(o3), {disbursed: 0, pending: 0});

  const [, over] = await race('different refs cannot collectively overdraw by one piastre',
    () => record(a, o4, 60, 'balance-a'), () => record(b, o4, 35.01, 'balance-b'));
  assert.equal(over.success, false);
  assert.equal(Number(over.available_balance), 35);
  assert.equal(await txnCount('balance-b'), 0);
  assert.equal((await record(b, o4, 35, 'balance-exact')).success, true);
  assert.deepEqual(await totals(o4), {disbursed: 95, pending: 0});

  await actor(a, o5);
  await actor(b, adminId);
  const [, overReserved] = await race('owner reservation blocks concurrent manual overdraw',
    () => request(a, o5, 40), () => record(b, o5, 55.01, 'over-reservation'));
  assert.equal(overReserved.success, false);
  assert.deepEqual(await totals(o5), {disbursed: 0, pending: 40});

  await actor(a, o6);
  assert.equal((await request(a, o6, 95.01)).success, false);
  const valid = await request(a, o6, 40);
  assert.ok(valid.success);
  await actor(a, adminId);
  await actor(b, o6);
  const [, tooMuch] = await race('approval serializes with owner request',
    () => approve(a, valid.settlement_id), () => request(b, o6, 55.01));
  assert.equal(tooMuch.success, false);
  assert.deepEqual(await totals(o6), {disbursed: 40, pending: 0});

  await actor(a, o7);
  const once = await request(a, o7, 95);
  assert.ok(once.success);
  await actor(a, adminId);
  await actor(b, adminId);
  const [, approvedReplay] = await race('duplicate concurrent approval is idempotent',
    () => approve(a, once.settlement_id), () => approve(b, once.settlement_id));
  assert.ok(approvedReplay.success && approvedReplay.idempotent);
  assert.equal(approvedReplay.settlement_id, once.settlement_id);
  assert.equal((await one(observer, "SELECT count(*)::int AS n FROM transactions WHERE type='payout_disbursed' AND metadata->>'settlement_id'=$1", [once.settlement_id])).n, 1);
  assert.deepEqual(await totals(o7), {disbursed: 95, pending: 0});

  console.log(JSON.stringify({postgres: version, isolatedLoopback: true, distinctClientPids: true, observedRealLockWaits: cases, realPayments: 0, hostedWrites: 0}, null, 2));
} finally {
  await Promise.allSettled(clients.map(conn => conn.end()));
}
