// The device envelope is not the signed-in inbox record. Do not copy arbitrary
// fields, amounts, contact information, titles, or message text into FCM.
type Fields = Record<string, unknown>;
const idShape = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function fields(value: unknown): Fields {
  return value && typeof value === "object" && !Array.isArray(value) ? value as Fields : {};
}

function id(value: unknown): string | undefined {
  if (typeof value !== "string" || !idShape.test(value)) return undefined;
  return value.toLowerCase();
}

function firstId(...values: unknown[]): string {
  for (const value of values) {
    const parsed = id(value);
    if (parsed) return parsed;
  }
  return "";
}

const routingKinds = new Set([
  "chat", "reschedule_request", "reschedule_requested", "booking_reschedule_request", "subscription",
]);

export function privacyEnvelope(input: unknown) {
  const record = fields(input);
  const snake = id(record.user_id);
  const camel = id(record.userId);
  if ((record.user_id != null && !snake) || (record.userId != null && !camel) || (snake && camel && snake !== camel)) {
    return null;
  }
  const userId = snake ?? camel;
  if (!userId) return null;

  const metadata = fields(record.metadata);
  const kind = typeof record.type === "string" && record.type.length <= 40
    ? record.type.trim().toLowerCase() : "";
  const type = routingKinds.has(kind) ? kind : "info";
  const retired = type === "subscription";
  const bookingId = retired ? "" : firstId(record.booking_id, record.bookingId, metadata.booking_id, metadata.bookingId);
  const tournamentId = retired ? "" : firstId(metadata.championship_id, metadata.tournament_id,
    metadata.tournamentId, record.championship_id, record.tournament_id);
  const teamId = retired ? "" : firstId(metadata.team_id, metadata.teamId, record.team_id, record.teamId);

  return {
    userId,
    notification: {title: "VSP", body: "Open VSP to see your update. افتح VSP لمراجعة التنبيه."},
    data: {
      click_action: "FLUTTER_NOTIFICATION_CLICK",
      type,
      notification_id: firstId(record.id),
      recipient_user_id: userId,
      bookingId,
      tournamentId,
      championship_id: tournamentId,
      teamId,
    },
  };
}
