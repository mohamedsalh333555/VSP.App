import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const root = process.env.VSP_REPO_ROOT ?? new URL('../../', import.meta.url);
const path = name => root instanceof URL ? new URL(name, root) : root + '/' + name;
const migrationName = 'supabase/migrations/20261216155200_owner_payout_exact_cents.sql';
const migration = process.env.VSP_PAYOUT_FIXTURE_SQL ?? readFileSync(path(migrationName), 'utf8');
const source = readFileSync(path('supabase/migrations/20261128090000_p0_security_definer_auth_hardening.sql'), 'utf8');
const rpc = 'public.request_owner_payout_settlement_atomic';
const declaration = 'CREATE OR REPLACE FUNCTION ' + rpc + '(';
const baseline = source.slice(source.indexOf(declaration)).split('$function$',2).join('$function$') + '$function$;';
const { PGlite } = await import(process.env.PGLITE_MODULE ?? '@electric-sql/pglite');
const db = new PGlite();
const owner = '10000000-0000-0000-0000-000000000001';
try {
  await db.exec(`
    CREATE SCHEMA auth;
    CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql AS $$ SELECT NULL::uuid $$;
    CREATE FUNCTION public.vsp_is_service_or_db_owner() RETURNS boolean LANGUAGE sql AS $$ SELECT true $$;
    CREATE FUNCTION public.is_admin_or_cofounder(uuid) RETURNS boolean LANGUAGE sql AS $$ SELECT false $$;
    CREATE ROLE fixture_client;
    CREATE TABLE users (id uuid, role text, name text, phone text, is_blocked boolean, p2p_instapay text, p2p_vodafone text, p2p_bank text);
    CREATE TABLE bookings (owner_id uuid, payment_method text, payment_source text, payment_status text, is_paid boolean, status text, deposit_paid numeric, total_price numeric);
    CREATE TABLE payout_settlements (id uuid DEFAULT gen_random_uuid(), owner_id uuid, amount numeric, method text, destination text, status text, created_at timestamptz, updated_at timestamptz);
    CREATE TABLE transactions (user_id uuid, amount numeric, type text, status text, payment_method text, metadata jsonb, created_at timestamptz, updated_at timestamptz);
    CREATE TABLE notifications (user_id uuid, title text, body text, type text, is_read boolean, created_at timestamptz);
    INSERT INTO users VALUES ('${owner}', 'owner', 'Synthetic Owner', NULL, false, 'fixture-destination', NULL, NULL);
  `);
  const proc = () => db.query(`SELECT oid::text, proacl::text, prosecdef, proconfig, proargdefaults::text FROM pg_proc WHERE oid='${rpc}(uuid,numeric,text,text)'::regprocedure`).then(r => r.rows[0]);
  const request = amount => db.query(`SELECT ${rpc}($1,$2::numeric) AS reply`, [owner,amount]).then(r => r.rows[0].reply);
  const writes = () => db.query('SELECT (SELECT count(*) FROM payout_settlements)::int AS settlements, (SELECT count(*) FROM transactions)::int AS ledger').then(r => r.rows[0]);
  await db.exec('CREATE FUNCTION ' + rpc + '(uuid,numeric,text,text) RETURNS jsonb LANGUAGE sql AS $$ SELECT NULL::jsonb $$');
  await assert.rejects(db.exec(migration), /Unexpected owner payout request RPC source/);
  await db.exec('DROP FUNCTION ' + rpc + '(uuid,numeric,text,text)');
  await db.exec(baseline);
  await db.exec('REVOKE ALL ON FUNCTION ' + rpc + '(uuid,numeric,text,text) FROM PUBLIC; GRANT EXECUTE ON FUNCTION ' + rpc + '(uuid,numeric,text,text) TO fixture_client');
  const before = await proc();
  await db.exec(migration);
  assert.deepEqual(await proc(), before, 'preserves identity, defaults, definer, search path and ACL');
  assert.equal((await request('0.01')).success, false, 'zero balance cannot fund one piaster');
  for (const amount of ['0.004', '0', '-1', 'Infinity', '-Infinity', 'NaN', null]) {
    assert.equal((await request(amount)).success, false, 'invalid amount: ' + amount);
  }
  assert.deepEqual(await writes(), {settlements: 0, ledger: 0});
  await db.exec(`INSERT INTO bookings VALUES ('${owner}', 'paymob', 'paymob', 'paid', true, 'completed', 0, 10.1)`);
  assert.equal((await request('9.61')).success, false, 'reject one piaster over');
  assert.deepEqual(await writes(), {settlements: 0, ledger: 0});
  const exact = await request('9.6000');
  assert.equal(exact.success, true);
  assert.equal(exact.available_balance, 0, 'use the same rounded balance through return and validation');
  assert.equal((await db.query('SELECT amount, metadata->>\'remaining_balance_after\' AS remaining FROM transactions')).rows[0].remaining, '0.00');
  assert.equal((await request('0.01')).success, false, 'existing pending guard unchanged');
  assert.deepEqual(await writes(), {settlements: 1, ledger: 1});
  console.log('PASS: guarded baseline, preserved ACL and settings, exact boundary, invalid amounts, zero balance, consistent remaining balance, pending guard');
} finally {
  await db.close();
}
