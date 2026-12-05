import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/features/player/widgets/champion/most_active_teams_sheet.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final language in ['ar', 'en']) {
    testWidgets('activity sheet keeps one request and retries failure in $language',
        (tester) async {
      final requests = <Completer<List<MostActiveTeamEntry>>>[];
      final rebuild = ValueNotifier(0);
      addTearDown(rebuild.dispose);

      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder<int>(
              valueListenable: rebuild,
              builder: (_, __, ___) => MostActiveTeamsSheet(
                loadRanking: () {
                  final request = Completer<List<MostActiveTeamEntry>>();
                  requests.add(request);
                  return request.future;
                },
              ),
            ),
          ),
        ),
      );
      expect(requests, hasLength(1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      rebuild.value++;
      await tester.pump();
      expect(requests, hasLength(1));

      requests.single.completeError(StateError('fixture failure'));
      await tester.pumpAndSettle();
      final retry = find.text(language == 'ar' ? 'حاول مرة أخرى' : 'Try again');
      final empty = find.text(language == 'ar'
          ? 'لا توجد تحديات مكتملة في هذا الموسم حتى الآن.'
          : 'No completed challenges recorded yet.');
      expect(retry, findsOneWidget);
      expect(empty, findsNothing);

      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pump();
      expect(requests, hasLength(2));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      requests.last.complete(const []);
      await tester.pumpAndSettle();
      expect(empty, findsOneWidget);
      expect(retry, findsNothing);
      expect(requests, hasLength(2));
    });
  }

  testWidgets('activity sheet renders API order and challenge counts',
      (tester) async {
    final fixture = MostActiveTeamEntry.fromJson({
      'activity_rank': 1,
      'team_id': 'test-team',
      'team_name': 'Aswan Test Team',
      'governorate': 'Aswan',
      'approved_challenges_count': 18,
      'season_year': 2027,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MostActiveTeamsSheet(loadRanking: () async => [fixture]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aswan Test Team'), findsOneWidget);
    expect(find.text('18 ch'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
  });
}
