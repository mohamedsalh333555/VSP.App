import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_verification_modal.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Payment stays unconfirmed and recovery is reachable: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 500);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final ar = locale.languageCode == 'ar';
        final capture = GlobalKey();
        var openBookings = 0;

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            theme: AppTheme.darkTheme,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: RepaintBoundary(key: capture, child: child!),
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => PaymentVerificationModal.show(
                    context: context,
                    bookingId: 'mock_checkout_pending',
                    isArabic: ar,
                    onGoToBookings: () {
                      openBookings++;
                      Navigator.of(context, rootNavigator: true).pop();
                    },
                  ),
                  child: const Text('Open synthetic pending payment'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open synthetic pending payment'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final button = find.text(ar ? 'حجوزاتي' : 'My Bookings');
        expect(
          find.text(ar ? 'جاري التحقق من الدفع' : 'Verifying payment'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            ar
                ? 'الحجز بيتأكد بعد وصول التأكيد'
                : 'booking is not confirmed yet',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            ar ? 'استلام تفويض السداد البنكي' : 'Bank payment authorized',
          ),
          findsNothing,
        );
        expect(button, findsNothing);
        await captureJourney(
          tester,
          capture,
          'payment-verification-initial-$locale',
        );

        await tester.pump(const Duration(seconds: 38));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text(ar ? 'الدفع قيد التحقق' : 'Payment still pending'),
          findsOneWidget,
        );
        expect(
          find.textContaining(ar ? 'ما تدفعش تاني' : 'don’t pay again'),
          findsOneWidget,
        );
        expect(openBookings, 0);
        await captureJourney(
          tester,
          capture,
          'payment-verification-delayed-$locale',
        );
        await tester.ensureVisible(button);
        await tester.pump(const Duration(milliseconds: 300));
        expect(button.hitTestable(), findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(openBookings, 1);
        expect(find.byType(PaymentVerificationModal), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
