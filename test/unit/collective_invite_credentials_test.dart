import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/collective_invite_credentials.dart';

void main() {
  const payload = <String, dynamic>{
    'booking_id': 'fixture-booking',
    'status': 'confirmed',
    'active': true,
    'invite_token': 'fixture-token',
    'invite_code': 'FIXTURE',
  };

  CollectiveInviteCredentials? parse(Map<String, dynamic>? data) =>
      CollectiveInviteCredentials.fromConfirmed(
        data,
        bookingId: 'fixture-booking',
      );

  test('accepts confirmed active credentials for exactly this booking', () {
    final invite = parse(payload);
    expect(invite?.token, 'fixture-token');
    expect(invite?.code, 'FIXTURE');
  });

  test('does not expose a code or link for unpaid or inactive bookings', () {
    expect(parse(null), isNull);
    for (final status in [
      null,
      'pending',
      'cancelled',
      'expired',
      'completed',
    ]) {
      expect(parse({...payload, 'status': status}), isNull, reason: '$status');
    }
    expect(parse({...payload, 'active': false}), isNull);
    expect(parse({...payload, 'active': 'true'}), isNull);
  });

  test(
    'rejects stale booking IDs and missing, invalid or blank credentials',
    () {
      expect(parse({...payload, 'booking_id': 'different-fixture'}), isNull);
      expect(parse({...payload, 'invite_token': ''}), isNull);
      expect(parse({...payload, 'invite_code': '   '}), isNull);
      expect(parse({...payload, 'invite_code': 123456}), isNull);
    },
  );
}
