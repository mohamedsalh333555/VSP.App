import assert from 'node:assert/strict';
import { createHmac, webcrypto } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { stripTypeScriptTypes } from 'node:module';
import { test } from 'node:test';
import { runInNewContext } from 'node:vm';
import * as shared from '../../supabase/functions/_shared/strongest_paid_paymob.ts';

const getCode = async (kind) => stripTypeScriptTypes((await readFile(
  new URL(`../../supabase/functions/${kind}/index.ts`, import.meta.url), 'utf8',
)).replace(/^import\s[\s\S]+?;\s*$/gm, ''));
const checkoutCode = await getCode('create_paymob_intention');
const webhookCode = await getCode('paymob_webhook');
const id = 'STRONGEST_FIXTURE';
const caller = '00000000-0000-4000-8000-000000000123';

function harness({ enabled, distinct = true, trusted = true, providerMode = 'success' } = {}) {
  const env = {
    PAYMOB_SECRET_KEY: 'test-not-a-secret', PAYMOB_PUBLIC_KEY: 'test-public-key',
    PAYMOB_HMAC_SECRET: 'test-fixture-hmac', PAYMOB_INTEGRATION_ID_CARD: '1', PAYMOB_INTEGRATION_ID_WALLET: '2',
    PAYMOB_INTEGRATION_ID_STRONGEST_CARD: distinct ? '3' : '1', VSP_STRONGEST_PAID_EDGE_ENABLED: enabled,
  };
  const records = [];
  const calls = [];
  let claim = 0, associated = false;
  const pending = { amount: 30, captain_user_id: caller, payment_status: 'pending', paymob_order_id: '9001' };
  const rows = {
    users: { name: 'Fixture Player', phone: '01000000000' },
    strongest_team_orders: pending, tournament_orders: pending,
    bookings: { id: 'fdd86cbb-c4cf-4287-aa95-505cffc78755', stadium_id: 'field', status: 'pending', total_price: 100, created_by_user_id: caller, locked_until: '2999-01-01T00:00:00Z' },
    platform_fee_config: { booking_vsp_rate: 0.05, booking_paymob_rate: 0.0265, booking_paymob_fixed_fee: 3, paymob_applies_to_electronic: true },
  };
  const client = {
    auth: { async getUser() { calls.push(['authenticate']); return { data: { user: trusted ? { id: caller } : null } }; } },
    from(table) {
      calls.push(['table', table]);
      const q = {
        select: () => q, eq: () => q, neq: () => q, or: () => q, lt: () => q, gt: () => q,
        limit: async () => ({ data: [] }),
        maybeSingle: async () => ({ data: rows[table] }),
        update: () => q,
        insert: async () => ({ data: null }),
      };
      return q;
    },
    async rpc(name, params) {
      calls.push([name, params]);
      if (name === 'resolve_strongest_paid_callback') {
        assert.equal(params.p_provider_order, '9001');
        return { data: associated ? { kind: 'reservation', reference: id } : { kind: 'none' } };
      }
      assert.equal(name, 'transition_strongest_paid_seat');
      if (params.p_action === 'claim_dispatch') {
        assert.equal(params.p_captain, caller);
        assert.equal(params.p_gross_cents, 3530);
        return { data: { success: ++claim === 1, dispatch: claim === 1, error: 'DISPATCH_ALREADY_CLAIMED' } };
      }
      if (params.p_action === 'associate_provider') {
        assert.equal(params.p_provider_order, '9001');
        associated = true;
      }
      return { data: { success: true } };
    },
  };
  const handlers = [checkoutCode, webhookCode].map((code) => {
    let fn;
    runInNewContext(code, {
      ...shared, serve(handler) { fn = handler; },
      Deno: { env: { get: (name) => env[name] } }, createClient: () => client,
      Request, Response, URL, URLSearchParams, TextEncoder, Uint8Array, crypto: webcrypto,
      console: { log() {}, warn() {}, error() {} },
      async fetch(url, options) {
        assert.equal(url, 'https://accept.paymob.com/v1/intention/');
        records.push(JSON.parse(options.body));
        if (providerMode === 'timeout') throw Error('fixture transport timeout');
        if (providerMode === 'malformed') return Response.json({ intention_order_id: 9001 });
        if (providerMode === 'conflicting') return Response.json({ intention_order_id: 9001, payment_keys: [{ order_id: 9002 }], client_secret: 'synthetic' });
        return Response.json({ intention_order_id: 9001, client_secret: 'synthetic+only' });
      },
    });
    assert.ok(fn);
    return fn;
  });
  return {
    env, records, calls,
    checkout: (payload = { booking_id: id, is_tournament_payment: true, amount_egp: 4 }) =>
      handlers[0](new Request('https://fixture.invalid/intention', { method: 'POST',
        headers: { Authorization: 'Bearer fixture' }, body: JSON.stringify(payload) })),
    webhook: ({ patch, hint, invalidSignature = false } = {}) => {
      const obj = {
        amount_cents: 3530, created_at: '2026-01-02T12:34:56Z', currency: 'EGP', error_occured: false,
        has_parent_transaction: true, id: 43, integration_id: 3, is_3d_secure: true,
        is_auth: false, is_capture: true, is_refunded: false, is_standalone_payment: false,
        is_voided: false, order: { id: 9001 }, owner: 77, pending: false,
        source_data: { pan: '4242', sub_type: 'Visa', type: 'card' }, success: true, ...patch,
      };
      const sig = createHmac('sha512', env.PAYMOB_HMAC_SECRET).update([
        obj.amount_cents, obj.created_at, obj.currency, obj.error_occured, obj.has_parent_transaction,
        obj.id, obj.integration_id, obj.is_3d_secure, obj.is_auth, obj.is_capture, obj.is_refunded,
        obj.is_standalone_payment, obj.is_voided, obj.order.id, obj.owner, obj.pending,
        obj.source_data.pan, obj.source_data.sub_type, obj.source_data.type, obj.success,
      ].join('')).digest('hex');
      if (hint) obj.special_reference = hint; // unsigned field, intentionally added after signing
      return handlers[1](new Request(`https://fixture.invalid/webhook?hmac=${invalidSignature ? 'f'.repeat(128) : sig}`, {
        method: 'POST', body: JSON.stringify({ obj }),
      }));
    },
  };
}

test('closed by default after auth without DB lookup or Paymob transport; mislabelled and non-distinct blocked', async () => {
  for (const h of [harness(), harness({ enabled: 'true', distinct: false })]) {
    for (const is_tournament_payment of [true, false]) {
      const res = await h.checkout({ booking_id: id, is_tournament_payment });
      assert.equal(res.status, 503);
      assert.equal((await res.json()).code, shared.PAUSED_CODE);
    }
    assert.deepEqual(h.calls, [['authenticate'], ['authenticate']]);
    assert.deepEqual(h.records, []);
  }
  const untrusted = harness({ enabled: 'true', trusted: false });
  assert.equal((await untrusted.checkout()).status, 401);
  assert.deepEqual(untrusted.calls, [['authenticate']]);
  assert.deepEqual(untrusted.records, []);
});

test('only one committed claim sends, uses trusted pricing and dedicated integration', async () => {
  const h = harness({ enabled: 'true' });
  const res = await Promise.all([h.checkout(), h.checkout()]);
  assert.deepEqual(res.map(r => r.status).sort(), [200, 409]);
  assert.equal(h.records.length, 1);
  assert.equal(h.records[0].amount, 3530);
  assert.deepEqual(h.records[0].payment_methods, [3]);
  assert.equal(h.records[0].special_reference, id);
  assert.equal(new URL((await res.find(r => r.ok).json()).checkout_url).searchParams.get('clientSecret'), 'synthetic+only');
});

test('ambiguous timeout or missing provider data holds attempt and never transmits again', async () => {
  for (const providerMode of ['timeout', 'malformed', 'conflicting']) {
    const h = harness({ enabled: 'true', providerMode });
    const res = await h.checkout();
    assert.equal(res.status, 503);
    assert.equal((await res.json()).code, 'PROVIDER_OUTCOME_UNCERTAIN');
    assert.equal((await h.checkout()).status, 409);
    assert.equal(h.records.length, 1);
    assert.equal(h.calls.filter(([, p]) => p?.p_action === 'record_uncertain').length, 1);
  }
});

test('HMAC gates routing; signed order decides where to record even if unsigned hint is a booking', async () => {
  const h = harness({ enabled: 'true' });
  assert.equal((await h.checkout()).status, 200);
  h.env.VSP_STRONGEST_PAID_EDGE_ENABLED = 'false'; // pausing new checkouts leaves callbacks working
  const before = h.calls.length;
  assert.equal((await h.webhook({ invalidSignature: true })).status, 401);
  assert.equal(h.calls.slice(before).filter(([name]) => name === 'resolve_strongest_paid_callback').length, 0);
  const fakeBooking = 'fdd86cbb-c4cf-4287-aa95-505cffc78755';
  const valid = await h.webhook({ hint: fakeBooking });
  assert.equal(valid.status, 200);
  assert.equal((await valid.json()).code, 'CAPTURE_RECORDED');
  const settled = h.calls.find(([, p]) => p?.p_action === 'settle_capture')[1];
  assert.equal(settled.p_reference, id);
  assert.equal(settled.p_provider_order, '9001');
  assert.equal(settled.p_gross_cents, 3530);
  assert.equal(h.calls.filter(([n,t]) => n === 'table' && t === 'bookings').length, 0);
});

test('unmapped dedicated payment cannot fall into an old branch; ambiguous capture and currency never settle', async () => {
  const h = harness({ enabled: 'true' });
  assert.equal((await h.webhook()).status, 503);
  assert.equal((await h.checkout()).status, 200);
  assert.equal((await h.webhook({ patch: { currency: 'USD' } })).status, 503);
  assert.equal((await h.webhook({ patch: { is_capture: false } })).status, 503);
  assert.equal((await h.webhook({ patch: { integration_id: 1 }, hint: id })).status, 503);
  assert.equal((await h.webhook({ patch: { pending: true } })).status, 200);
  assert.equal(h.calls.filter(([, p]) => p?.p_action === 'settle_capture').length, 0);
});

test('existing booking and generic tournament paths retain original transport and integration IDs', async () => {
  const h = harness();
  assert.equal((await h.checkout({ booking_id: 'TOURN_old', is_tournament_payment: true })).status, 200);
  assert.equal((await h.checkout({ booking_id: 'fdd86cbb-c4cf-4287-aa95-505cffc78755' })).status, 200);
  assert.deepEqual(h.records.map(x => x.payment_methods), [[1, 2], [1, 2]]);
  assert.deepEqual(h.records.map(x => x.amount), [3530, 11065]);
  assert.equal(h.calls.filter(([n]) => n === 'transition_strongest_paid_seat').length, 0);
  const another = await h.webhook({ patch: { integration_id: 1 } });
  assert.notEqual((await another.json()).code, 'STRONGEST_PROVIDER_ORDER_UNVERIFIED');
  assert.equal(h.calls.filter(([n]) => n === 'resolve_strongest_paid_callback').length, 0);
});
