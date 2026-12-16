import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_bottom_bar.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final (width, scale) in [
      (320.0, 1.0),
      (320.0, 1.5),
      (360.0, 2.0),
      (390.0, 1.0),
      (430.0, 1.0),
      (568.0, 1.0),
      (768.0, 1.0),
    ]) {
      testWidgets(
        'collective booking control fits and keeps the subtotal: $locale $width $scale',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, width == 568 ? 320 : 680);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final ar = locale.languageCode == 'ar';
          var players = 4;
          await tester.pumpWidget(
            MaterialApp(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.darkTheme,
              locale: locale,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                bottomNavigationBar: StatefulBuilder(
                  builder: (context, setState) => BookingBottomBar(
                    isOpenJoin: true,
                    isPrivate: true,
                    onPrivateChanged: (_) {},
                    initialPlayersCount: players,
                    maxPlayersCount: 12,
                    onPlayersCountChanged: (n) => setState(() => players = n),
                    hasBallOption: true,
                    isBallRented: false,
                    onBallRentedChanged: (_) {},
                    ballPrice: 12.5,
                    totalPrice: 105.75,
                    depositAmount: 0,
                    needsDeposit: false,
                    isSlotSelected: true,
                    isLoading: false,
                    onConfirmPressed: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              ar ? 'سعر الملعب والإضافات' : 'Pitch and extras subtotal',
            ),
            findsOneWidget,
          );
          expect(find.text(ar ? '105.75 ج.م' : '105.75 EGP'), findsOneWidget);
          final add = find.byIcon(Iconsax.add_copy);
          await tester.ensureVisible(add);
          await tester.pumpAndSettle();
          expect(add.hitTestable(), findsOneWidget);
          await tester.tap(add);
          await tester.pumpAndSettle();
          expect(players, 5);
          final confirm = find.byKey(const ValueKey('booking-bottom-confirm'));
          await tester.ensureVisible(confirm);
          await tester.pumpAndSettle();
          expect(confirm.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
