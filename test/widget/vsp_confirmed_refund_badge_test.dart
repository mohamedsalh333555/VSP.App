import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models/booking_models.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/widgets/refund_badge_widget.dart';

Booking booking({String? channel, String? reference}) {
  final when = DateTime.utc(2026, 12, 16);
  return Booking(
    id: 'booking-fixture',
    stadiumId: 'pitch-fixture',
    stadiumName: 'Fixture',
    ownerId: 'owner-fixture',
    startTime: when,
    endTime: when,
    bookingType: BookingType.personal,
    isPrivate: true,
    rentBall: false,
    totalPrice: 100,
    paymentMethod: 'card',
    status: BookingStatus.cancelled,
    createdByUserId: 'player-fixture',
    createdAt: when,
    paymentTransactionId: 'original-payment-only',
    displayRefundRef: 'derived-ref',
    refundChannel: channel,
    refundTransactionId: reference,
  );
}

void main() {
  for (final ar in [false, true]) {
    testWidgets('refund badge uses only recorded refund facts ar=$ar', (
      tester,
    ) async {
      Future<void> show(Booking b) => tester.pumpWidget(
        MaterialApp(
          locale: Locale(ar ? 'ar' : 'en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: RefundBadgeWidget.fromBooking(b)),
        ),
      );
      await show(booking());
      await tester.pumpAndSettle();
      expect(find.text(ar ? 'تم الاسترداد' : 'Refunded'), findsOneWidget);
      expect(find.textContaining('original-payment-only'), findsNothing);
      expect(find.textContaining('derived-ref'), findsNothing);
      expect(find.textContaining('100'), findsNothing);
      await show(booking(channel: 'card', reference: ' confirmed-ref '));
      await tester.pumpAndSettle();
      expect(find.textContaining('confirmed-ref'), findsOneWidget);
      expect(find.textContaining('3–5'), findsNothing);
      expect(find.textContaining('للظهور في بنكك'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
