// An adapter, not an enablement decision. Accounting state is in the
// service-only RPC; this module never retries or declares a payment refundable.
type Gateway = { rpc: (name: string, params: Record<string, unknown>) => Promise<{ data?: any; error?: unknown }> };
type ProviderTransport = () => Promise<Response>;
const EDGE_PAID_GATE = "VSP_STRONGEST_PAID_EDGE_ENABLED";
const PAUSED_CODE = "STRONGEST_TEAM_PAID_CHECKOUT_UNAVAILABLE";
export function strongestCheckoutEnabled(flag: string | undefined): boolean {
  return flag === "true";
}
export { EDGE_PAID_GATE, PAUSED_CODE };

// Use a dedicated card-only integration; its ID is in Paymob’s signed HMAC
// fields. Keep the value pinned in the webhook after pausing new checkout.
export function strongestCardIntegration(raw: string | undefined, card: string | undefined, wallet: string | undefined): number | null {
  if (!raw || !/^[1-9][0-9]*$/.test(raw)) return null;
  const id = Number(raw);
  return Number.isSafeInteger(id) && id !== Number(card) && id !== Number(wallet) ? id : null;
}

export async function dispatchStrongestCheckout(gateway: Gateway, args: {
  reference: string; captain: string; grossCents: number; send: ProviderTransport;
}) {
  const route = async (action: string, fields: Record<string, unknown> = {}) =>
    gateway.rpc("transition_strongest_paid_seat", {
      p_reference: args.reference, p_action: action, ...fields,
    });
  if (!Number.isSafeInteger(args.grossCents) || args.grossCents <= 0 || args.grossCents > 2147483647) {
    return { ok: false, status: 400, code: "INVALID_GROSS" };
  }
  let claim;
  try {
    claim = await route("claim_dispatch", { p_captain: args.captain, p_gross_cents: args.grossCents });
  } catch {
    // Claim might be committed. Never attempt transport on an uncertain claim.
    return { ok: false, status: 503, code: "DISPATCH_CLAIM_UNCERTAIN" };
  }
  if (claim.error || !claim.data?.success || claim.data?.dispatch !== true) {
    return { ok: false, status: claim.error ? 503 : 409, code: claim.data?.error || "DISPATCH_REFUSED" };
  }

  const uncertain = async () => {
    try { await route("record_uncertain"); } catch { /* committed claim still retains inventory */ }
    return { ok: false, status: 503, code: "PROVIDER_OUTCOME_UNCERTAIN" };
  };
  try {
    const res = await args.send(); // The ONLY transport call for this claim.
    if (!res.ok) return uncertain();
    const result = await res.json();
    const normalizeOrder = (value: unknown) => typeof value === "string" ? value.trim()
      : Number.isSafeInteger(value) ? String(value) : "";
    const primary = normalizeOrder(result.intention_order_id);
    const keys = Array.isArray(result.payment_keys) ? result.payment_keys : [];
    const keyOrders = keys.map((key: { order_id?: unknown }) => normalizeOrder(key?.order_id));
    const providerOrder = primary || keyOrders[0] || "";
    if (!/^[1-9][0-9]*$/.test(providerOrder) ||
        keyOrders.some((id: string) => id !== providerOrder) ||
        typeof result.client_secret !== "string" || !result.client_secret.trim()) {
      return uncertain();
    }
    const stored = await route("associate_provider", { p_provider_order: providerOrder });
    if (stored.error || stored.data?.success !== true) return uncertain();
    return { ok: true, providerOrder, clientSecret: result.client_secret };
  } catch {
    return uncertain();
  }
}

// Invoke only after the real SHA-512 HMAC check passed. Paymob signs the
// numeric order ID, but the merchant/special reference is not a signed field.
export async function routeStrongestSignedCallback(gateway: Gateway, evidence: {
  transactionId: string; orderId: string; amountCents: number; referenceHint: string; obj: any; dedicatedCallback: boolean;
}) {
  const { transactionId, orderId, amountCents, referenceHint, obj } = evidence;
  const mapped = await gateway.rpc("resolve_strongest_paid_callback", {
    p_provider_order: orderId,
    p_reference_hint: referenceHint.startsWith("STRONGEST_") ? referenceHint : null,
  });
  // Don't fall through to branches chosen by an unsigned hint during an outage.
  if (mapped.error || !mapped.data) return { handled: true, status: 503, code: "PAYMENT_MAPPING_UNAVAILABLE" };
  const kind = mapped.data.kind;
  if (kind === "legacy") {
    return { handled: false, legacyReference: mapped.data.reference };
  }
  if (kind === "legacy_unbound") return { handled: true, status: 503, code: "LEGACY_PROVIDER_ORDER_UNVERIFIED" };
  if (kind === "reservation_unbound") return { handled: true, status: 503, code: "PROVIDER_ORDER_NOT_YET_ASSOCIATED" };
  if (kind === "none") {
    return referenceHint.startsWith("STRONGEST_")
      ? { handled: true, status: 503, code: "UNKNOWN_STRONGEST_PROVIDER_ORDER" }
      : { handled: false };
  }
  if (kind !== "reservation" || typeof mapped.data.reference !== "string" ||
      !mapped.data.reference.startsWith("STRONGEST_")) {
    return { handled: true, status: 503, code: "PAYMENT_MAPPING_UNAVAILABLE" };
  }
  if (!evidence.dedicatedCallback) return { handled: true, status: 503, code: "STRONGEST_INTEGRATION_MISMATCH" };
  const reference = mapped.data.reference;

  // Only a fully explicit capture is accepted. Ambiguous sale/authorization
  // flags are held for provider inquiry; their semantics must be sandbox-proven.
  if (obj.pending === true) return { handled: true, status: 200, code: "PAYMENT_PENDING" };
  const capture = obj.currency === "EGP" && obj.success === true && obj.pending === false &&
    obj.error_occured === false && obj.is_capture === true && obj.is_auth === false &&
    obj.is_voided === false && obj.is_refunded === false &&
    Number.isSafeInteger(amountCents) && amountCents > 0 && amountCents <= 2147483647;
  const changed = await gateway.rpc("transition_strongest_paid_seat", {
    p_reference: reference,
    p_action: capture ? "settle_capture" : "record_uncertain",
    p_provider_order: orderId,
    p_txn: transactionId,
    p_gross_cents: amountCents <= 2147483647 ? amountCents : null,
  });
  if (changed.error || !changed.data) return { handled: true, status: 503, code: "PAYMENT_REVIEW_WRITE_FAILED" };
  if (capture && changed.data.success === true) return { handled: true, status: 200, code: "CAPTURE_RECORDED" };
  if (changed.data.reconciliation_required === true) return { handled: true, status: 503, code: "PAYMENT_RECONCILIATION_REQUIRED" };
  return { handled: true, status: 503, code: "PAYMENT_NOT_CONFIRMED" };
}
