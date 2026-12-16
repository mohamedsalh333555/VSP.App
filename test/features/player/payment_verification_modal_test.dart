import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_verification_modal.dart';

void main() {
  group('PaymentVerificationModal honest status', () {
    testWidgets('Renders 3-step verification modal with Arabic texts', (
      tester,
    ) async {
      bool goToBookingsCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentVerificationModal(
              bookingId: 'test_booking_123',
              isArabic: true,
              onGoToBookings: () => goToBookingsCalled = true,
            ),
          ),
        ),
      );

      // Initial active state
      expect(find.text('جاري التحقق من الدفع'), findsOneWidget);
      expect(find.text('طلب التحقق من الدفع'), findsOneWidget);
      expect(find.text('استلام تفويض السداد البنكي'), findsNothing);
      expect(find.text('التحقق من حالة الدفع'), findsOneWidget);
      expect(find.text('تأكيد الحجز وإصدار التذكرة'), findsOneWidget);
      expect(goToBookingsCalled, isFalse);

      // Wait 40 seconds for prolonged wait state to activate (threshold: 38s)
      await tester.pump(const Duration(seconds: 40));

      // After 38s prolonged wait, reassurance and quick actions should appear
      expect(find.text('الدفع قيد التحقق'), findsOneWidget);
      expect(find.text('حجوزاتي'), findsOneWidget);
      expect(find.text('دعم واتساب'), findsOneWidget);
      expect(find.textContaining('ما تدفعش تاني'), findsOneWidget);

      // Tap Go to Bookings
      await tester.ensureVisible(find.text('حجوزاتي'));
      await tester.tap(find.text('حجوزاتي'));
      expect(goToBookingsCalled, isTrue);
    });

    testWidgets('Renders English verification modal and transitions smoothly', (
      tester,
    ) async {
      bool goToBookingsCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentVerificationModal(
              bookingId: 'test_booking_456',
              isArabic: false,
              onGoToBookings: () => goToBookingsCalled = true,
            ),
          ),
        ),
      );

      // Initial English state
      expect(find.text('Verifying payment'), findsOneWidget);
      expect(find.text('Verification requested'), findsOneWidget);
      expect(find.text('Bank payment authorized'), findsNothing);
      expect(find.text('Check payment status'), findsOneWidget);
      expect(find.text('Confirm booking and issue ticket'), findsOneWidget);

      // Advance clock past 38 seconds
      await tester.pump(const Duration(seconds: 40));

      expect(find.text('Payment still pending'), findsOneWidget);
      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('WhatsApp support'), findsOneWidget);
      expect(find.textContaining('don’t pay again'), findsOneWidget);

      await tester.ensureVisible(find.text('My Bookings'));
      await tester.tap(find.text('My Bookings'));
      expect(goToBookingsCalled, isTrue);
    });
  });
}
