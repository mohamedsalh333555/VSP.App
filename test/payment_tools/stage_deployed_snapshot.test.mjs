import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {LIVE_SUPABASE, STAGING_SUPABASE, paymentEnvironment, confirmsTestRefund, TEST_CARD} from '../../supabase/functions/_shared/paymob_stage.mjs';

const inspect = relative => readFileSync(new URL(relative, import.meta.url), 'utf8');
const webhook = inspect('../../supabase/functions/paymob_webhook/index.ts');
const refund = inspect('../../supabase/functions/process_paymob_refund/index.ts');

test('server payment modes reject mismatched projects and unavailable test config', () => {
  const env = pairs => key => pairs[key];
  assert.equal(paymentEnvironment(env({SUPABASE_URL: STAGING_SUPABASE, VSP_PAYMOB_MODE: 'live'})), null);
  assert.equal(paymentEnvironment(env({SUPABASE_URL: STAGING_SUPABASE, VSP_PAYMOB_MODE: 'test'})), null);
  assert.deepEqual(paymentEnvironment(env({SUPABASE_URL: LIVE_SUPABASE, VSP_PAYMOB_MODE: 'live'})), {mode: 'live'});
  assert.equal(paymentEnvironment(env({SUPABASE_URL: LIVE_SUPABASE, VSP_PAYMOB_MODE: 'test'})), null);
});
test('late ordinary booking capture remains a durable review, not a gateway refund', () => {
  const start = webhook.indexOf('if (existingBooking.status === "cancelled" || existingBooking.status === "expired")');
  assert.ok(start >= 0);
  const end = webhook.indexOf('const paidAmountEgp', start);
  assert.ok(end > start);
  const selected = webhook.slice(start, end);
  assert.match(selected, /record_late_booking_capture_for_review/);
  assert.doesNotMatch(selected, /fetch\s*\(|void_refund|record_booking_gateway_refund_atomic/);
});
test('ordinary refund dispatch requires claim and completion requires confirmed distinct provider refund', () => {
  const claim = refund.indexOf('claim_booking_gateway_refund_atomic');
  const completion = refund.indexOf('const refundConfirmed');
  assert.ok(claim > 0 && completion > claim);
  const dispatch = refund.indexOf('transaction_id: Number(paymobTxnId)', claim);
  assert.ok(dispatch > claim && dispatch < completion);
  const contract = refund.slice(completion, refund.indexOf('const refundTxnId', completion));
  assert.match(contract, /refundResponse\.success === true/);
  assert.match(contract, /refundResponse\.pending === false/);
  assert.match(contract, /refundResponse\.is_refund === true/);
  assert.match(contract, /providerRefundId !== paymobTxnId/);
});
test('synthetic test refund acknowledgement must agree on original transaction, cents, and integration', () => {
  const fixture = {is_live: false, parent_transaction: {id: '10001'}, amount_cents: 9575, integration_id: TEST_CARD};
  assert.equal(confirmsTestRefund(fixture, '10001', 9575), true);
  assert.equal(confirmsTestRefund({...fixture, amount_cents: 9576}, '10001', 9575), false);
  assert.equal(confirmsTestRefund({...fixture, parent_transaction: {id: '10002'}}, '10001', 9575), false);
  assert.equal(confirmsTestRefund({...fixture, is_live: true}, '10001', 9575), false);
});
