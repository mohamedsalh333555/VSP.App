import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_bottom_bar.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets('booking action fits 320px with large text in ${locale.languageCode}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var taps = 0;
      final ar = locale.languageCode == 'ar';
      Future<void> show({required bool selected, bool loading = false}) =>
          tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: Scaffold(bottomNavigationBar: BookingBottomBar(
          isOpenJoin: false, isPrivate: false, onPrivateChanged: (_) {},
          initialPlayersCount: 0, maxPlayersCount: 10, onPlayersCountChanged: (_) {},
          hasBallOption: false, isBallRented: false, onBallRentedChanged: (_) {},
          ballPrice: 0, totalPrice: 1200, depositAmount: 0, needsDeposit: false,
          isSlotSelected: selected, isLoading: loading,
          onConfirmPressed: () => taps++,
        )),
      ));
      final action = find.byKey(const ValueKey('booking-bottom-confirm'));
      await show(selected: false);
      await tester.pumpAndSettle();
      await tester.tap(action);
      expect(taps, 0);
      await show(selected: true);
      await tester.pumpAndSettle();
      final amount = find.text(ar ? '1200 ج.م' : '1200 EGP');
      expect(amount, findsOneWidget);
      expect(tester.getBottomLeft(amount).dy, lessThan(tester.getTopLeft(action).dy));
      await tester.tap(action);
      expect(taps, 1);
      await show(selected: true, loading: true);
      await tester.pump();
      await tester.tap(action);
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
