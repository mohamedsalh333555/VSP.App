import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_bottom_bar.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final language in ['ar', 'en']) {
    testWidgets('booking totals and CTA fit 320px in $language', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var confirmed = false;
      await tester.pumpWidget(MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          bottomNavigationBar: BookingBottomBar(
            isOpenJoin: false,
            isPrivate: true,
            onPrivateChanged: (_) {},
            initialPlayersCount: 1,
            maxPlayersCount: 10,
            onPlayersCountChanged: (_) {},
            hasBallOption: false,
            isBallRented: false,
            onBallRentedChanged: (_) {},
            ballPrice: 0,
            totalPrice: 300,
            depositAmount: 0,
            needsDeposit: false,
            isSlotSelected: true,
            isLoading: false,
            onConfirmPressed: () => confirmed = true,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final action = find.text(language == 'ar' ? 'تأكيد الحجز' : 'Confirm booking');
      expect(action, findsOneWidget);
      expect(find.text(language == 'ar' ? '300 ج.م' : '300 EGP'), findsOneWidget);
      await tester.tap(action);
      expect(confirmed, isTrue);
    });
  }
}
