// Booking-only staging candidate. Authority comes only from server configuration.
export const STAGING_SUPABASE = "https://vtwgqyxglevcsxwdmhop.supabase.co";
export const LIVE_SUPABASE = "https://mktqkddbcddrxjxabdua.supabase.co";
export const LIVE_RETURN = "https://vspapp.online/payment-callback";
export const TEST_CARD = 5772488;
const TEST_NOTIFY = STAGING_SUPABASE + "/functions/v1/paymob_webhook";
const REFUND = "https://accept.paymob.com/api/acceptance/void_refund/refund";

export function paymentEnvironment(env) {
  const project = (env("SUPABASE_URL") ?? "").replace(/\/$/, "");
  const mode = env("VSP_PAYMOB_MODE");
  if (project === LIVE_SUPABASE && (mode == null || mode === "" || mode === "live")) {
    return { mode: "live" };
  }
  if (project !== STAGING_SUPABASE || mode !== "test") return null;
  const secret = env("PAYMOB_SECRET_KEY") ?? "";
  const publicKey = env("PAYMOB_PUBLIC_KEY") ?? "";
  const redirection = env("VSP_PAYMOB_TEST_RETURN_URL") ?? "";
  const hmac = env("PAYMOB_HMAC_SECRET") ?? "";
  if (!/^(?:egy_)?sk_test_[A-Za-z0-9_-]{12,}$/.test(secret) || !/^(?:egy_)?pk_test_[A-Za-z0-9_-]{12,}$/.test(publicKey) ||
      !/^\S{12,}$/.test(hmac) || env("PAYMOB_INTEGRATION_ID_CARD") !== String(TEST_CARD) ||
      env("PAYMOB_API_KEY") || env("PAYMOB_HMAC") || env("PAYMOB_INTEGRATION_ID_WALLET") || env("PAYMOB_INTEGRATION_ID_STRONGEST_CARD") ||
      env("VSP_PAYMOB_ATTESTED_WEBHOOK_URL") !== TEST_NOTIFY) return null;
  // Restricted to exact URL syntax in the owner's website deployment namespace.
  // Assign only after verifying that exact deployment has staging-only configuration.
  if (!/^https:\/\/vspwebsite-[a-z0-9-]+-mohamedsalh333555s-projects\.vercel\.app\/payment-callback$/.test(redirection)) return null;
  return { mode: "test", secret, publicKey, redirection, hmac, notification: TEST_NOTIFY };
}

export function allowsTestBooking(value) {
  return typeof value === "string" && /^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(value);
}

export function allowTestCallback(obj, bookingId, reference) {
  return allowsTestBooking(bookingId) && allowsTestBooking(reference) &&
    bookingId.toLowerCase() === reference.toLowerCase() &&
    (obj.integration_id === TEST_CARD || obj.integration_id === String(TEST_CARD)) &&
    obj.currency === "EGP" && (obj.is_live == null || obj.is_live === false);
}

export async function sendStagingRefund(environment, txnId, amountCents, request) {
  if (environment?.mode !== "test" || !/^(?:egy_)?sk_test_[A-Za-z0-9_-]{12,}$/.test(environment.secret) ||
      !/^[1-9][0-9]*$/.test(txnId) || !Number.isSafeInteger(Number(txnId)) ||
      !Number.isSafeInteger(amountCents) || amountCents <= 0) throw new Error("Invalid test refund parameters");
  return await request(REFUND, {
    method: "POST", redirect: "error",
    headers: { Authorization: `Token ${environment.secret}`, "Content-Type": "application/json" },
    body: JSON.stringify({ transaction_id: txnId, amount_cents: String(amountCents) }),
  });
}

export function confirmsTestRefund(response, originalId, cents) {
  const parent = response.parent_transaction?.id ?? response.parent_transaction;
  const responseCents = response.amount_cents;
  const integrationId = response.integration_id;
  return response.is_live === false && String(parent ?? "") === originalId &&
    (responseCents === cents || responseCents === String(cents)) &&
    (integrationId === TEST_CARD || integrationId === String(TEST_CARD));
}
