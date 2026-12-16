import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/owner/widgets/account/owner_payout_otp_dialog.dart';
import 'package:vsp_application/features/owner/widgets/tournament/tournament_dashboard_dialogs.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_bottom_bar.dart';
import 'package:vsp_application/features/player/widgets/chat/chat_dialogs.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _NoWriteAuth extends ChangeNotifier implements AuthProvider {
  @override
  Null get currentUser => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final (id, scene, lang, width, height, scale, keyboard) in const [
    (48, 'collective', 'ar', 320, 568, 1.0, 0.0),
    (49, 'collective', 'ar', 320, 568, 1.5, 0.0),
    (50, 'collective', 'ar', 360, 800, 1.0, 0.0),
    (54, 'collective', 'en', 320, 568, 1.0, 0.0),
    (55, 'collective', 'en', 320, 568, 1.5, 0.0),
    (56, 'collective', 'en', 360, 800, 1.0, 0.0),
    (57, 'collective', 'en', 390, 844, 1.0, 0.0),
    (58, 'collective', 'en', 430, 932, 1.0, 0.0),
    (344, 'collective', 'ar', 320, 568, 1.0, 240.0),
    (345, 'collective', 'ar', 360, 800, 2.0, 0.0),
    (348, 'collective', 'en', 320, 568, 1.0, 240.0),
    (349, 'collective', 'en', 360, 800, 2.0, 0.0),
    (350, 'collective', 'en', 390, 844, 1.0, 240.0),
    (553, 'chat-report', 'ar', 320, 568, 1.5, 0.0),
    (558, 'chat-report', 'ar', 568, 320, 1.0, 0.0),
    (566, 'chat-report', 'en', 568, 320, 1.0, 0.0),
    (585, 'cup-cancel', 'ar', 320, 568, 1.5, 0.0),
    (590, 'cup-cancel', 'ar', 568, 320, 1.0, 0.0),
    (592, 'cup-cancel', 'en', 320, 568, 1.0, 0.0),
    (593, 'cup-cancel', 'en', 320, 568, 1.5, 0.0),
    (595, 'cup-cancel', 'en', 360, 800, 2.0, 0.0),
    (598, 'cup-cancel', 'en', 568, 320, 1.0, 0.0),
    (601, 'cup-delete', 'ar', 320, 568, 1.5, 0.0),
    (603, 'cup-delete', 'ar', 360, 800, 2.0, 0.0),
    (608, 'cup-delete', 'en', 320, 568, 1.0, 0.0),
    (609, 'cup-delete', 'en', 320, 568, 1.5, 0.0),
    (611, 'cup-delete', 'en', 360, 800, 2.0, 0.0),
    (734, 'payout-auth', 'ar', 568, 320, 1.0, 0.0),
    (737, 'payout-auth', 'en', 320, 568, 1.5, 0.0),
    (742, 'payout-auth', 'en', 568, 320, 1.0, 0.0),
  ]) {
    testWidgets(
      'Work pixel row $id: $scene $lang ${width}x$height ${scale}x, inset $keyboard',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width.toDouble(), height.toDouble());
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final auth = _NoWriteAuth();
        addTearDown(auth.dispose);
        final ar = lang == 'ar';
        bool? confirmed;
        const name = 'Aswan Summer Five-a-side Football Cup';
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              locale: Locale(lang),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  viewInsets: EdgeInsets.only(bottom: keyboard),
                ),
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  bottomNavigationBar: scene != 'collective'
                      ? null
                      : BookingBottomBar(
                          isOpenJoin: true,
                          isPrivate: true,
                          onPrivateChanged: (_) {},
                          initialPlayersCount: 4,
                          maxPlayersCount: 12,
                          onPlayersCountChanged: (_) {},
                          hasBallOption: true,
                          isBallRented: true,
                          onBallRentedChanged: (_) {},
                          ballPrice: 12,
                          totalPrice: 312,
                          depositAmount: 0,
                          needsDeposit: false,
                          isSlotSelected: true,
                          isLoading: false,
                          onConfirmPressed: () =>
                              fail('Fixture must not create a booking'),
                        ),
                  body: scene == 'collective'
                      ? null
                      : TextButton(
                          onPressed: () async {
                            switch (scene) {
                              case 'cup-cancel':
                                confirmed =
                                    await TournamentDashboardDialogs.showCancelTournamentConfirmation(
                                      context,
                                      tournamentName: name,
                                      teamsCount: 9,
                                      paidTeamsCount: 4,
                                    );
                              case 'cup-delete':
                                confirmed =
                                    await TournamentDashboardDialogs.showDeleteTournamentConfirmation(
                                      context,
                                      tournamentName: name,
                                    );
                              case 'chat-report':
                                ChatDialogs.showReportDialog(
                                  context,
                                  currentUserId: 'fixture-reporter',
                                  targetUserId: 'fixture-target',
                                  contextId: 'fixture-match',
                                  contextType: 'booking',
                                );
                              default:
                                confirmed = await OwnerPayoutOtpDialog.show(
                                  context,
                                );
                            }
                          },
                          child: const Text('Open Work fixture'),
                        ),
                ),
              ),
            ),
          ),
        );
        if (scene == 'collective') {
          expect(find.text(ar ? '312 ج.م' : '312 EGP'), findsOneWidget);
          final confirm = find.byKey(const ValueKey('booking-bottom-confirm'));
          await tester.ensureVisible(confirm);
          await tester.pumpAndSettle();
          expect(confirm.hitTestable(), findsOneWidget);
        } else {
          await tester.tap(find.text('Open Work fixture'));
          await tester.pumpAndSettle();
          final dismissal = find.text(ar ? 'إلغاء' : 'Cancel').last;
          await tester.ensureVisible(dismissal);
          await tester.pumpAndSettle();
          expect(dismissal.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(dismissal);
          await tester.pumpAndSettle();
          if (scene != 'chat-report') expect(confirmed, isFalse);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
