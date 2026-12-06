import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { stripTypeScriptTypes } from 'node:module';
import { test } from 'node:test';
import { runInNewContext } from 'node:vm';

// Run with Node 24: node --test scripts/strongest_team_checkout_gate_test.mjs
// Execute the actual Edge handler with all upstream interfaces replaced.
const sourceUrl = new URL('../supabase/functions/create_paymob_intention/index.ts', import.meta.url);
const source = (await readFile(sourceUrl, 'utf8')).replace(/^import [^\n]+\n/gm, '');
const code = stripTypeScriptTypes(source);
const callerId = 'test-captain';
const bookingId = '6f660479-377a-4818-95e7-89da558393f6';

function harness({ authorized = true } = {}) {
  const database = [], requests = [];
  const env = {
    PAYMOB_SECRET_KEY: 'synthetic',
    PAYMOB_PUBLIC_KEY: 'synthetic',
    SUPABASE_URL: 'https://not-resolved.invalid',
    SUPABASE_SERVICE_ROLE_KEY: 'synthetic',
    PAYMOB_INTEGRATION_ID_CARD: '1',
    PAYMOB_INTEGRATION_ID_WALLET: '2',
  };
  const card = { name: 'Test Captain', phone: '01000000000' };
  const booking = {
    id: bookingId, stadium_id: 'test-field', total_price: 100, status: 'pending',
    created_by_user_id: callerId, locked_until: '2999-01-01T00:00:00Z',
    start_time: '2998-01-01T00:00:00Z', end_time: '2998-01-01T01:00:00Z',
  };
  const pending = { captain_user_id: callerId, payment_status: 'pending', amount: 30 };
  const fee = {
    paymob_applies_to_electronic: true, booking_vsp_rate: 0.05,
    booking_paymob_rate: 0.0265, booking_paymob_fixed_fee: 3,
  };
  const rows = { users: card, bookings: booking, tournament_orders: pending, strongest_team_orders: pending, platform_fee_config: fee };
  const supabase = {
    auth: { getUser: async () => ({ data: { user: authorized ? { id: callerId } : null }, error: authorized ? null : Error('bad auth') }) },
    from(table) {
      assert.ok(table in rows, 'unexpected DB table: ' + table);
      database.push(table);
      const query = {
        select: () => query, eq: () => query, neq: () => query, lt: () => query,
        gt: () => query, or: () => query, update: () => query,
        limit: async () => ({ data: [] }),
        maybeSingle: async () => ({ data: rows[table] }),
      };
      return query;
    },
  };
  let handler;
  runInNewContext(code, {
    serve(fn) { handler = fn; }, createClient: () => supabase,
    Deno: { env: { get: (key) => env[key] } }, Response, console: { log() {}, error() {} },
    async fetch(url, options) {
      requests.push({ url, payload: JSON.parse(options.body) });
      // No network access. A successful fixture is only for unaffected controls
      // and to prove a regression reaches this boundary without the gate.
      return Response.json({ intention_order_id: 'fixture-order', client_secret: 'fixture-client-secret' });
    },
  });
  return {
    requests, database,
    call: (payload, token = 'synthetic') => handler(new Request('https://function.invalid', {
      method: 'POST', headers: token ? { Authorization: 'Bearer ' + token } : {},
      body: JSON.stringify(payload),
    })),
  };
}

test('two competing pending Strongest Team orders cannot obtain any checkout', async () => {
  const h = harness();
  const result = await Promise.all([
    h.call({ booking_id: 'STRONGEST_orderA', is_tournament_payment: true }),
    h.call({ booking_id: 'STRONGEST_orderB', is_tournament_payment: true }),
  ]);
  for (const res of result) {
    assert.equal(res.status, 409);
    assert.deepEqual(await res.json(), {
      code: 'STRONGEST_TEAM_PAID_CHECKOUT_UNAVAILABLE',
      error: 'Paid Strongest Team registration is temporarily unavailable.',
    });
  }
  assert.deepEqual(h.requests, []);
  assert.deepEqual(h.database, []);
});

test('Strongest Team references stay blocked when client mislabels the payment', async () => {
  const h = harness();
  for (const params of [{}, { is_tournament_payment: false }, { is_tournament_payment: false, subscription_order_id: 'fixture' }]) {
    const res = await h.call({ booking_id: 'STRONGEST_orderA', ...params });
    assert.equal(res.status, 409);
    assert.equal((await res.json()).code, 'STRONGEST_TEAM_PAID_CHECKOUT_UNAVAILABLE');
  }
  assert.deepEqual(h.requests, []);
  assert.deepEqual(h.database, []);
});

test('authentication still runs before the Strongest Team gate', async () => {
  const h = harness({ authorized: false });
  assert.equal((await h.call({ booking_id: 'STRONGEST_orderA' })).status, 401);
  assert.equal((await h.call({ booking_id: 'STRONGEST_orderA' }, null)).status, 401);
  assert.deepEqual(h.requests, []);
});

test('ordinary booking and generic tournament still obtain their own checkout using canonical data', async () => {
  const h = harness();
  const booking = await h.call({ booking_id: bookingId, amount_egp: 99999 });
  const tournament = await h.call({ booking_id: 'TOURN_orderA', is_tournament_payment: true, amount_egp: 0 });
  assert.equal(booking.status, 200);
  assert.equal(tournament.status, 200);
  assert.deepEqual(h.requests.map(({ url, payload }) => [url, payload.special_reference, payload.amount]), [
    ['https://accept.paymob.com/v1/intention/', bookingId, 11065],
    ['https://accept.paymob.com/v1/intention/', 'TOURN_orderA', 3530],
  ]);
});

test('retired routes stay retired and never reach Paymob', async () => {
  const h = harness();
  for (const payload of [
    { booking_id: 'TOURN_1V1_order', is_tournament_payment: true },
    { booking_id: 'LEAGUE_order', is_tournament_payment: true },
    { booking_id: bookingId, subscription_order_id: 'retired' },
  ]) {
    assert.equal((await h.call(payload)).status, 410);
  }
  assert.deepEqual(h.requests, []);
});
