import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';
import 'package:vsp_application/core/ui/tokens/vsp_tokens.dart';
import 'package:vsp_application/data/models/team_models.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/owner_operational_finance_card.dart';
import 'package:vsp_application/features/player/widgets/my_team/team_stats_header.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  test('legacy geometry delegates to the canonical design scale', () {
    expect(VSPSpacing.xs, VSPDSSpacing.xxs);
    expect(VSPSpacing.page, VSPDSSpacing.pageHorizontal);
    expect(VSPRadius.card, VSPDSRadius.card);
    expect(VSPSize.buttonHeight, VSPDSizes.buttonHeight);
  });

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets(
      'finance and team pilot fit 320px across states: ${locale.languageCode}',
      (tester) async {
        final isArabic = locale.languageCode == 'ar';
        tester.view.physicalSize = const Size(320, 680);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final payoutLabel = isArabic ? 'سحب' : 'Withdraw';
        final pointsLabel = isArabic ? 'نقاط الترتيب' : 'Points';
        var payoutRequests = 0;
        final team = Team(
          id: 'test',
          name: 'Team',
          captainName: 'Captain',
          captainImageUrl: '',
          date: '',
          stadium: '',
          pricePerPerson: 0,
          currentPlayers: 7,
          maxPlayers: 12,
          points: 18,
        );

        Future<void> pump(double balance) async {
          await tester.pumpWidget(
            MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.5)),
                child: child!,
              ),
              home: Scaffold(
                body: ListView(
                  children: [
                    OwnerOperationalFinanceCard(
                      collectedOnline: 123456789,
                      onlinePending: 1400,
                      onlineHeld: 125,
                      availableBalance: balance,
                      upcomingValue: 500,
                      isProOwner: false,
                      onOpenLedger: () {},
                      onRequestPayout: () => payoutRequests++,
                      isArabic: isArabic,
                    ),
                    TeamStatsHeader(
                      team: team,
                      membersCount: 7,
                      isArabic: isArabic,
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await pump(0);
        final payout = find.text(payoutLabel);
        expect(payout.hitTestable(), findsOneWidget);
        await tester.tap(payout.hitTestable());
        await tester.pumpAndSettle();
        expect(payoutRequests, 0);
        expect(
          find.text(
            isArabic
                ? 'لا يوجد رصيد متاح للسحب حالياً'
                : 'No balance is currently available for withdrawal',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 3));

        await pump(150);
        expect(payout.hitTestable(), findsOneWidget);
        await tester.tap(payout.hitTestable());
        await tester.pumpAndSettle();
        expect(payoutRequests, 1);
        final collectedAmount = tester.widget<Text>(find.text('123456789'));
        expect(collectedAmount.style?.color, VSPDSSemanticColors.textPrimary);

        final points = find.text(pointsLabel);
        await tester.scrollUntilVisible(points, 200);
        expect(points, findsOneWidget);
        expect(find.text('18'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
