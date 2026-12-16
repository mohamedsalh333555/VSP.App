import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/repositories/season_xp_repository.dart';
import 'package:vsp_application/features/player/widgets/champion/season_xp_board.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

Map<String, dynamic> row(String id, String name, num xp) => {
  'team_id': id,
  'team': {'name': name, 'logo_url': null},
  'total_xp': xp,
  'current_shield': 'gold',
  'weighted_challenges_count': 10,
};

void main() {
  test('XP board preserves tied ranks from the standings response', () {
    final teams = SeasonXpEntry.fromRows([
      {...row('1', 'Team One', 1800), 'rank': 1},
      {...row('2', 'Team Two', 1800), 'rank': 1},
      {...row('3', 'Team Three', 1500), 'rank': 3},
    ]);
    expect(teams.map((it) => it.rank), [1, 1, 3]);
  });

  testWidgets('own card shows rank outside leaderboard and next shield', (
    tester,
  ) async {
    final one = SeasonXpEntry.fromRow(row('1', 'Leader', 1900), 1);
    final mine = SeasonXpEntry.fromRow(row('2', 'My Squad', 1500), 51);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SeasonXpBoard(
            governorate: 'Aswan',
            sport: 'Football',
            loadOverride: () async =>
                (year: 2027, leaders: [one], ownTeams: [mine], hasTeam: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your team'), findsOneWidget);
    expect(find.text('#51'), findsOneWidget);
    expect(find.text('Next shield: Platinum'), findsOneWidget);
    expect(find.text('Leader'), findsOneWidget);
  });
  for (final challenges in <num?>[59.5, 60, null]) {
    testWidgets(
      'season XP and Immortal qualification stay separate: $challenges',
      (tester) async {
        final mine = SeasonXpEntry.fromRow({
          ...row('2', 'My Squad', 15000),
          'current_shield': 'legendary',
          'weighted_challenges_count': challenges,
        }, 1);
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: SeasonXpBoard(
                governorate: 'Aswan',
                sport: 'Football',
                loadOverride: () async => (
                  year: 2027,
                  leaders: const <SeasonXpEntry>[],
                  ownTeams: [mine],
                  hasTeam: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Season XP: 15000'), findsOneWidget);
        expect(find.text('Next shield: Immortal'), findsOneWidget);
        if (challenges == null) {
          expect(
            find.text('Eligible challenge balance is unavailable'),
            findsOneWidget,
          );
          expect(find.textContaining('of 60'), findsNothing);
        } else {
          expect(
            find.text(
              'Weighted eligible challenges: ${challenges == 60 ? 60 : 59.5} of 60',
            ),
            findsOneWidget,
          );
        }
        expect(
          find.text('The shield updates after eligibility is confirmed'),
          challenges == 60 ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('0.5 weighted challenges to go'),
          challenges == 59.5 ? findsOneWidget : findsNothing,
        );
      },
    );
  }
}
