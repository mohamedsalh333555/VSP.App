import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/booking_success_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final language in ['ar', 'en']) {
    testWidgets('Booking reference is accessible at narrow width in $language',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final day = DateTime(2027, 1, 2, 19);
      final booking = Booking(
        id: 'abcdef123456',
        stadiumId: 'stadium',
        stadiumName: 'Aswan',
        ownerId: 'owner',
        startTime: day,
        endTime: day.add(const Duration(hours: 1)),
        bookingType: BookingType.personal,
        isPrivate: true,
        rentBall: false,
        totalPrice: 120,
        paymentMethod: 'online',
        status: BookingStatus.confirmed,
        createdByUserId: 'player',
        createdAt: day,
      );
      await tester.pumpWidget(MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.35)),
          child: child!,
        ),
        home: BookingSuccessScreen(booking: booking),
      ));
      // Advance the initial checkmark and let the delayed confetti start.
      await tester.pump(const Duration(seconds: 1));
      final copy = find.byWidgetPredicate((w) =>
          w is IconButton &&
          w.tooltip ==
              (language == 'ar' ? 'نسخ رابط الحجز' : 'Copy booking link'));
      expect(find.text('ABCDEF12'), findsOneWidget);
      expect(copy, findsOneWidget);
      expect(tester.getSize(copy).shortestSide, greaterThanOrEqualTo(48));
      await tester.ensureVisible(copy);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(copy);
      await tester.pump();
      expect(copied, contains(booking.id));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
