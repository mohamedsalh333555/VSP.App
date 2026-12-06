# Paymob Test staging candidate (standard booking only)

This review does not set any remote variables, alter the merchant dashboard, or
deploy functions/migrations. Do not point it at Live or run it with real accounts
or a real payment card. Legacy Live behavior for the canonical VSP Live project is
unchanged; all other project/mode combinations are rejected.

## Match the candidate before enabling
- Use the approved isolated VSP Supabase staging project and the same revision
  for all three functions: `create_paymob_intention`, `paymob_webhook`, and
  `process_paymob_refund`. Verify the migration registry against the candidate,
  including the December 6 late-capture/atomic refund migration. Do not deploy
  only one function or blindly replay older migrations.
- Check that the website return page and admin dashboard use only staging data;
  identify their exact ready deployments. Install an isolated app build with the
  staging project and verify the deep link returns to that build. Verify the
  staging return page does not expose callback details in third-party analytics.
- In the secure staging configuration only, set `VSP_PAYMOB_MODE=test`,
  `PAYMOB_INTEGRATION_ID_CARD=5772488`, the Paymob Test-mode secret/public
  pair, and the dashboard-confirmed HMAC (those variable names match the #86
  offline preflight). Do not install a generic/shared `PAYMOB_API_KEY` or any
  legacy HMAC fallback, wallet or tournament integration ID. Use synthetic player and owner accounts.
- Set `VSP_PAYMOB_ATTESTED_WEBHOOK_URL` to the exact staging project
  `/functions/v1/paymob_webhook` only after confirming the Test integration's
  processed callback is that route; do not modify the Live callback. Set
  `VSP_PAYMOB_TEST_RETURN_URL` to the exact attested isolated Vercel
  `/payment-callback` URL, in the VSP website project namespace, no query or
  fragment. Check browser protection/redirect access for the test role separately.
- If the current staging uses shared/wallet/tournament configuration for other
  work, stop and arrange an isolated test project/merchant rather than overwriting
  it. No secrets in GitHub or chat. Paymob credentials may have an Egypt
  prefix; Test key syntax accepts optional `egy_`.

## Evidence required
1. Compare app fee disclosure, booked principal and checkout/provider gross in
   EGP. Confirm one Test-card transaction and a signed callback matching the
   Test integration and stored provider order. Compare app and admin status.
2. Cancel the synthetic booking and obtain Paymob Test's response for the refund.
   The draft calls the documented mode-specific secret endpoint with no legacy
   token exchange. It requires HTTP success and exact refund leg, amount, original
   transaction and Test evidence before marking the refund confirmed. If Paymob
   omits an evidence field, leave the durable claim pending and reconcile from
   the Test dashboard; do not retry it or assume a full refund was recorded.
3. Repeat the callback through an approved Test facility; verify one refund leg
   and no duplicate side effect. Signed parent notices are acknowledged in the
   Test path but are not accounting evidence by themselves.
4. Keep account deletion, tournaments, and wallets separate. Nothing in this
   booking-only smoke test proves their provider integration, and refunds should
   not be enabled live from this work alone.

References: [Paymob credential modes](https://developers.paymob.com/paymob-docs/need-help/setup-guides/getting-integration-credentials)
and [refund API](https://developers.paymob.com/paymob-docs/developers/manage-payment-apis/refund).
