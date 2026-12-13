import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/data/models/team_models.dart';
import 'package:vsp_application/features/player/widgets/champion/strongest_team_tab.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

StrongestTeamEvent event(
  String id,
  String status, {
  int? capacity = 8,
  int? count = 6,
  double fee = 0,
  DateTime? eventDate,
  List<Map<String, dynamic>> participants = const [],
  List<Map<String, dynamic>> scores = const [],
}) => StrongestTeamEvent(
  id: id,
  titleAr: 'بطولة $id',
  titleEn: 'Tournament $id',
  governorate: 'Aswan',
  venueName: 'Fixture Pitch',
  eventDate: eventDate ?? DateTime.now().add(const Duration(days: 3)),
  entryFeeEgp: fee,
  status: status,
  maxTeams: capacity,
  confirmedTeamCount: count,
  participants: participants,
  scores: scores,
);

Team team(String id, {String captainId = 'captain', int members = 5}) => Team(
  id: id,
  name: id,
  captainId: captainId,
  captainName: 'Captain',
  captainImageUrl: '',
  date: '',
  stadium: '',
  pricePerPerson: 0,
  currentPlayers: members,
  maxPlayers: 8,
  memberUids: List.generate(members, (index) => 'player-$index'),
);

Future<void> show(
  WidgetTester tester, {
  required List<StrongestTeamEvent> events,
  List<Team> teams = const [],
  String? viewer = 'captain',
  String language = 'en',
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 1100);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: StrongestTeamTab(
          selectedLocation: 'Aswan',
          onRetry: () {},
          loadSnapshot: (location) async {
            expect(location, 'Aswan');
            return (events: events, teams: teams, viewerId: viewer);
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const current = ValueKey('current-strongest-team-event');
const register = ValueKey('strongest-team-register');
const skills = ValueKey('strongest-team-skills');
const archive = ValueKey('strongest-team-archive');

void main() {
  for (final language in ['ar', 'en']) {
    testWidgets('event first, five skills then single eligible CTA in $language', (tester) async {
      await show(tester,
        language: language,
        events: [
          event('closed', 'registration_closed'),
          event('future', 'registration_open'),
        ],
        teams: [team('Team A')],
      );
      expect(find.byKey(current), findsOneWidget);
      expect(find.descendant(of: find.byKey(current),
        matching: find.textContaining('Fixture Pitch')), findsOneWidget);
      expect(find.text(language == 'ar' ? 'الفرق المؤكدة: 6 من 8' : 'Confirmed teams: 6 of 8'), findsOneWidget);
      expect(find.byKey(register), findsOneWidget);
      expect(tester.getTopLeft(find.byKey(current)).dy, lessThan(tester.getTopLeft(find.byKey(skills)).dy));
      expect(tester.getTopLeft(find.byKey(skills)).dy, lessThan(tester.getTopLeft(find.byKey(register)).dy));
      expect(tester.getTopLeft(find.byKey(register)).dy, lessThan(tester.getTopLeft(find.byKey(archive)).dy));
      final words = language == 'ar'
          ? ['السرعة', 'التسديد والكرة متحركة', 'ركلات الجزاء', 'اللمسة الأولى', '١ ضد ١']
          : ['Speed', 'Moving-ball shooting', 'Penalties', 'First touch', 'Final 1-on-1'];
      for (final word in words) {
        expect(find.textContaining(word), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('history, cancellation and stale open events are not current', (tester) async {
    await show(tester, events: [
      event('closed', 'registration_closed'),
      event('finished', 'completed'),
      event('cancelled', 'cancelled'),
      event('stale', 'registration_open', eventDate: DateTime.now().subtract(const Duration(days: 1))),
    ], teams: [team('Team A')]);
    expect(find.byKey(current), findsNothing);
    expect(find.byKey(register), findsNothing);
    expect(find.text('No current event'), findsOneWidget);
    expect(find.byKey(archive), findsOneWidget);
    expect(find.text('Tournament stale'), findsOneWidget);
  });

  testWidgets('member who is not captain sees why registration is unavailable', (tester) async {
    await show(tester, events: [event('open', 'registration_open')], viewer: 'member', teams: [team('Team A')]);
    expect(find.byKey(register), findsNothing);
    expect(find.text('Only a team captain can register a team.'), findsOneWidget);
  });

  testWidgets('captain of multiple teams cannot silently register the first', (tester) async {
    await show(tester, events: [event('open', 'registration_open')], teams: [team('Team A'), team('Team B')]);
    expect(find.byKey(register), findsNothing);
    expect(find.text('Registration here is available to captains of one team.'), findsOneWidget);
  });

  testWidgets('server capacity and pending registration prevent duplicate action', (tester) async {
    await show(tester, events: [event('open', 'registration_open', count: 8)], teams: [team('Team A')]);
    expect(find.byKey(register), findsNothing);
    expect(find.text('All team places are taken.'), findsOneWidget);
  });

  testWidgets('unknown server capacity has no CTA or hardcoded maximum', (tester) async {
    await show(tester, events: [event('open', 'registration_open', capacity: null)], teams: [team('Team A')]);
    expect(find.byKey(register), findsNothing);
    expect(find.text('Team capacity is not available'), findsOneWidget);
  });

  testWidgets('pending payment cannot start another checkout', (tester) async {
    await show(tester, events: [event('open', 'registration_open', participants: [
      {'team_id': 'Team A', 'registration_status': 'pending_payment'},
    ])], teams: [team('Team A')]);
    expect(find.byKey(register), findsNothing);
    expect(find.text('An existing registration has not been confirmed yet.'), findsOneWidget);
  });

  testWidgets('paid registration remains disabled before seat safety is fixed', (tester) async {
    await show(tester, events: [event('paid', 'registration_open', fee: 50)], teams: [team('Team A')]);
    expect(find.byKey(register), findsNothing);
    expect(find.text('Paid registration is not currently available.'), findsOneWidget);
  });

  testWidgets('unassessed is not zero; actual observed zero is provisional', (tester) async {
    const participants = [
      {'team_id': 'pending', 'registration_status': 'confirmed', 'total_weighted_score': 0, 'teams': {'name': 'Pending team'}},
      {'team_id': 'observed', 'registration_status': 'confirmed', 'total_weighted_score': 0, 'teams': {'name': 'Observed team'}},
    ];
    await show(tester, events: [
      event('ongoing', 'ongoing', participants: participants, scores: [
        {'team_id': 'observed', 'weighted_points': 0, 'raw_metric_value': 0},
      ]),
      event('completed', 'completed', participants: [
        {'team_id': 'observed', 'registration_status': 'confirmed', 'total_weighted_score': 9, 'final_rank': 1, 'teams': {'name': 'Observed team'}},
      ]),
    ]);
    expect(find.text('Provisional results'), findsOneWidget);
    expect(find.text('Final standings'), findsNothing);
    expect(find.text('Awaiting assessment'), findsOneWidget);
    expect(find.text('0.0 pts'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('strongest-team-archive-completed')));
    await tester.tap(find.byKey(const ValueKey('strongest-team-archive-completed')));
    await tester.pumpAndSettle();
    expect(find.text('Final standings'), findsOneWidget);
    final standings = find.byKey(const ValueKey('strongest-team-results-completed'));
    expect(find.descendant(of: standings, matching: find.text('1')), findsOneWidget);
    expect(find.descendant(of: standings, matching: find.text('Observed team')), findsOneWidget);
  });
}
