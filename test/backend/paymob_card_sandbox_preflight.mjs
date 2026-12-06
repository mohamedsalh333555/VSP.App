import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { inspectCardSandbox } from '../../scripts/paymob_card_sandbox_preflight.mjs';

const config = {
  VSP_PAYMOB_MODE: 'test',
  SUPABASE_URL: 'https://vtwgqyxglevcsxwdmhop.supabase.co',
  PAYMOB_INTEGRATION_ID_CARD: '5772488',
  PAYMOB_SECRET_KEY: 'egy_sk_test_fake_not_a_secret',
  PAYMOB_PUBLIC_KEY: 'egy_pk_test_fake_public_key',
  VSP_PAYMOB_ATTESTED_WEBHOOK_URL: 'https://vtwgqyxglevcsxwdmhop.supabase.co/functions/v1/paymob_webhook',
  PAYMOB_HMAC_SECRET: 'synthetic_fixture_only',
};
assert.equal(inspectCardSandbox(config).ready, true);
assert.equal(inspectCardSandbox(config).refundApproved, false);
assert.equal(inspectCardSandbox({}).ready, false);
for (const [key, value, problem] of [
  ['VSP_PAYMOB_MODE','live','test_mode_required'],
  ['SUPABASE_URL','https://example.supabase.co','wrong_supabase_project'],
  ['SUPABASE_URL',config.SUPABASE_URL+'.unsafe.example','wrong_supabase_project'],
  ['PAYMOB_SECRET_KEY','egy_sk_live_fake_live','test_secret_key_required'],
  ['PAYMOB_PUBLIC_KEY','egy_pk_live_fake_live','test_public_key_required'],
  ['PAYMOB_INTEGRATION_ID_CARD','5772489','wrong_test_card_integration'],
  ['VSP_PAYMOB_ATTESTED_WEBHOOK_URL',config.VSP_PAYMOB_ATTESTED_WEBHOOK_URL+'?redirect=1','staging_webhook_not_attested'],
  ['PAYMOB_HMAC_SECRET','','webhook_hmac_required'],
  ['PAYMOB_HMAC','legacy_fixture','legacy_hmac_fallback_present'],
  ['PAYMOB_API_KEY','shared_fixture','shared_api_key_present'],
  ['PAYMOB_INTEGRATION_ID_WALLET','5772488','non_card_integration_present'],
  ['PAYMOB_INTEGRATION_ID_STRONGEST_CARD','5772488','non_card_integration_present'],
]) {
  const result = inspectCardSandbox({...config, [key]:value});
  assert.equal(result.ready, false, key);
  assert.deepEqual(result.problems, [problem], key);
}
const run = (env) => spawnSync(process.execPath,['scripts/paymob_card_sandbox_preflight.mjs'],{env,encoding:'utf8'});
assert.equal(run(config).status,0);
const failed = run({...config, PAYMOB_SECRET_KEY: 'secret_marker_never_output'});
assert.equal(failed.status,1);
assert.match(failed.stdout,/test_secret_key_required/);
assert.doesNotMatch(failed.stdout + failed.stderr, /secret_marker|synthetic_fixture_only|fake_public/);
console.log('Card staging sandbox fixture: positive, 12 negative controls and CLI redaction passed.');
