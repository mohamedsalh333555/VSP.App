import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/repositories/booking/booking_domain_rules.dart';
import 'package:vsp_application/data/models.dart';

Booking readBooking({Object? lockedUntil, Object? paymobOrder}) =>
    Booking.fromFirestore({
      'stadium_id': 'fixture_pitch',
      'owner_id': 'fixture_owner',
      'created_at': '2027-01-01T10:00:00Z',
      'start_time': '2027-01-02T10:00:00Z',
      'end_time': '2027-01-02T11:00:00Z',
      'status': 'pending',
      if (lockedUntil != null) 'locked_until': lockedUntil,
      if (paymobOrder != null) 'paymob_order_id': paymobOrder,
    }, 'mock_payment_hold');

void main() {
  test(
    'gateway marker is read-only and is not proof a payment was collected',
    () {
      final booking = readBooking(paymobOrder: 'fixture_gateway_order');
      expect(booking.isAwaitingPaymobConfirmation, isTrue);
      expect(booking.isPaid, isFalse);
      expect(booking.toMap().containsKey('paymob_order_id'), isFalse);
      expect(
        booking
            .copyWith(status: BookingStatus.cancelled, paymentStatus: 'failed')
            .isAwaitingPaymobConfirmation,
        isFalse,
      );
      expect(
        readBooking(paymobOrder: ' ').isAwaitingPaymobConfirmation,
        isFalse,
      );
    },
  );

  test('server expiry overrides the legacy window and survives copying', () {
    final booking = readBooking(lockedUntil: '2027-01-01T12:15:00+02:00');
    expect(booking.lockedUntil, DateTime.utc(2027, 1, 1, 10, 15));
    expect(booking.toMap().containsKey('locked_until'), isFalse);
    expect(
      booking.copyWith(notes: 'unchanged hold').lockedUntil,
      booking.lockedUntil,
    );
    expect(
      BookingDomainRules.pendingCheckoutSeconds(
        booking,
        DateTime.utc(2027, 1, 1, 10, 14, 59, 950),
      ),
      1,
    );
    expect(
      BookingDomainRules.pendingCheckoutSeconds(
        booking,
        DateTime.utc(2027, 1, 1, 10, 15),
      ),
      0,
    );
    expect(
      BookingDomainRules.pendingCheckoutSeconds(
        booking,
        DateTime.utc(2027, 1, 1, 10, 17),
      ),
      0,
    );
  });

  test('legacy rows use creation time, not the time the checkout opens', () {
    for (final booking in [
      readBooking(),
      readBooking(lockedUntil: 'legacy malformed value'),
    ]) {
      expect(booking.lockedUntil, isNull);
      expect(
        BookingDomainRules.pendingCheckoutSeconds(
          booking,
          DateTime.utc(2027, 1, 1, 10, 7),
        ),
        60,
      );
      expect(
        BookingDomainRules.pendingCheckoutSeconds(
          booking,
          DateTime.utc(2027, 1, 1, 10, 8),
        ),
        0,
      );
    }
  });
}
