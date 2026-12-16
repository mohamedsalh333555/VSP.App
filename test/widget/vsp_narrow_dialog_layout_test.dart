import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/owner/widgets/tournament/tournament_dashboard_dialogs.dart';
import 'package:vsp_application/features/player/widgets/chat/chat_dialogs.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      for (final scale in [1.0, 1.5, 2.0]) {
        testWidgets(
          'sensitive dialog actions stay visible: $locale, $size, $scale',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final ar = locale.languageCode == 'ar';
            final results = <bool?>[];
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.darkTheme,
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Builder(
                  builder: (context) => Scaffold(
                    body: Column(
                      children: [
                        TextButton(
                          onPressed: () async => results.add(
                            await TournamentDashboardDialogs.showCancelTournamentConfirmation(
                              context,
                              tournamentName:
                                  'Fixture tournament with a long name',
                              teamsCount: 9,
                              paidTeamsCount: 3,
                            ),
                          ),
                          child: const Text('Fixture cancel'),
                        ),
                        TextButton(
                          onPressed: () async => results.add(
                            await TournamentDashboardDialogs.showDeleteTournamentConfirmation(
                              context,
                              tournamentName:
                                  'Fixture tournament with a long name',
                            ),
                          ),
                          child: const Text('Fixture delete'),
                        ),
                        TextButton(
                          onPressed: () => ChatDialogs.showReportDialog(
                            context,
                            currentUserId: 'mock_reporter',
                            targetUserId: 'mock_reported',
                            contextId: 'mock_context',
                            contextType: 'booking',
                          ),
                          child: const Text('Fixture report'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            for (final action in [
              'Fixture cancel',
              'Fixture delete',
              'Fixture report',
            ]) {
              await tester.tap(find.text(action));
              await tester.pumpAndSettle();
              final dialog = find.byType(AlertDialog);
              expect(dialog, findsOneWidget);
              final ctx = tester.element(dialog);
              final dismiss = find.descendant(
                of: dialog,
                matching: find.text(
                  action == 'Fixture report'
                      ? (ar ? 'إلغاء' : 'Cancel')
                      : AppLocalizations.of(ctx)!.cancel,
                ),
              );
              expect(dismiss.hitTestable(), findsOneWidget);
              expect(tester.takeException(), isNull);
              await tester.tap(dismiss);
              await tester.pumpAndSettle();
              expect(dialog, findsNothing);
              expect(tester.takeException(), isNull);
            }
            expect(results, [false, false]);
          },
        );
      }
    }
  }
}
