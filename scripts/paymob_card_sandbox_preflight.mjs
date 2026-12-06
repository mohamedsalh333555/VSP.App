#!/usr/bin/env node
// Configuration-only gate: no fetch, shell, secret printing, or writes.
import { pathToFileURL } from 'node:url';

const STAGING = 'https://vtwgqyxglevcsxwdmhop.supabase.co';
const INTEGRATION = '5772488';
const WEBHOOK = STAGING + '/functions/v1/paymob_webhook';
export function inspectCardSandbox(env) {
  const problems = [];
  const require = (pass, code) => { if (!pass) problems.push(code); };
  require(env.VSP_PAYMOB_MODE === 'test', 'test_mode_required');
  require([STAGING, STAGING + '/'].includes(env.SUPABASE_URL), 'wrong_supabase_project');
  require(env.PAYMOB_INTEGRATION_ID_CARD === INTEGRATION, 'wrong_test_card_integration');
  require(/^(?:egy_)?sk_test_[A-Za-z0-9_-]{12,}$/.test(env.PAYMOB_SECRET_KEY ?? ''), 'test_secret_key_required');
  require(/^(?:egy_)?pk_test_[A-Za-z0-9_-]{12,}$/.test(env.PAYMOB_PUBLIC_KEY ?? ''), 'test_public_key_required');
  require(env.VSP_PAYMOB_ATTESTED_WEBHOOK_URL === WEBHOOK, 'staging_webhook_not_attested');
  require(/^[^\s]{12,}$/.test(env.PAYMOB_HMAC_SECRET ?? ''), 'webhook_hmac_required');
  require(!env.PAYMOB_HMAC, 'legacy_hmac_fallback_present');
  require(!env.PAYMOB_INTEGRATION_ID_WALLET && !env.PAYMOB_INTEGRATION_ID_STRONGEST_CARD, 'non_card_integration_present');
  require(!env.PAYMOB_API_KEY, 'shared_api_key_present');
  return { ready: problems.length === 0, problems, scope: 'ordinary-egp-card-checkout-config-only', refundApproved: false };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const result = inspectCardSandbox(process.env);
  console.log(JSON.stringify(result));
  process.exitCode = result.ready ? 0 : 1;
}
