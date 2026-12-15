import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/gamification_repository.dart';
import 'package:vsp_application/core/repositories/season_xp_repository.dart';
import 'package:vsp_application/core/repositories/tournament_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/features/player/screens/champion_screen.dart';
import 'package:vsp_application/features/player/widgets/champion/strongest_team_tab.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _CompetitionPlayer extends ChangeNotifier implements AuthProvider {
  @override
  Null get currentUser => null;
  @override
  String get governorate => 'Aswan';
  @override
  final userModel = UserModel(
    uid: 'competition-fixture',
    name: 'Fixture Competitor',
    email: 'competition@example.invalid',
    role: 'player',
    governorate: 'Aswan',
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureTournaments extends Fake implements TournamentRepository {
  @override
  Stream<List<Championship>> getChampionshipsStream({
    String? governorate,
    String? sportType,
    bool isOwner = false,
    String? ownerId,
  }) {
    expect(governorate, 'Aswan');
    final start = DateTime.now().add(const Duration(days: 5));
    return Stream.value([
      Championship(
        id: 'fixture-cup',
        name: 'Aswan Fixture Cup',
        type: 'Cup',
        sportType: 'Football',
        logoUrl: '',
        startDate: start,
        endDate: start.add(const Duration(days: 7)),
        entryFee: 0,
        grandPrize: 0,
        maxTeams: 8,
        joinedTeams: const ['fixture-team'],
        ownerId: 'fixture-owner',
        governorate: 'Aswan',
        isApproved: true,
        creationFeePaid: true,
      ),
    ]);
  }
}

class _FixtureCompetition extends Fake implements GamificationRepository {
  @override
  Future<({String monthKey, List<MonthlyRankingEntry> teams})>
  getMonthlyCompetitiveRanking({
    String? monthKey,
    String? governorate,
    String? sport,
    int limit = 50,
    int offset = 0,
    bool throwOnError = false,
  }) async {
    expect(governorate, 'Aswan');
    return (
      monthKey: '2026-12',
      teams: [
        for (final rank in [1, 2, 3, 4])
          MonthlyRankingEntry.fromJson({
            'rank': rank,
            'team_id': 'monthly-$rank',
            'team_name': 'Monthly Fixture $rank',
            'governorate': 'Aswan',
            'sport_type': 'Football',
            'ranking_points': 30 - rank,
            'wins': 4,
            'draws': 0,
            'losses': 0,
            'month_key': '2026-12',
          }),
      ],
    );
  }

  @override
  Future<List<StrongestTeamEvent>> getStrongestTeamEvents({
    String? governorate,
    bool throwOnError = false,
  }) async {
    expect(governorate, 'Aswan');
    return [
      StrongestTeamEvent(
        id: 'fixture-strongest',
        titleAr: 'أقوى فريق تجريبي',
        titleEn: 'Fixture Strongest Team',
        governorate: 'Aswan',
        venueName: 'Aswan Fixture Pitch',
        eventDate: DateTime.now().add(const Duration(days: 5)),
        entryFeeEgp: 0,
        status: 'registration_open',
        maxTeams: 8,
        confirmedTeamCount: 2,
        participants: const [],
        scores: const [],
      ),
    ];
  }
}

class _FixtureXp extends SeasonXpRepository {
  @override
  Future<SeasonXpBoardData> load({
    required String governorate,
    required String sport,
    required Set<String> ownIds,
  }) async {
    expect(governorate, 'Aswan');
    return (
      year: 2027,
      leaders: [
        SeasonXpEntry(
          id: 'annual-fixture',
          name: 'Annual Fixture Team',
          logoUrl: null,
          shield: TeamShieldTier.fromCode('gold'),
          xp: 1700,
          challenges: 8,
          rank: 1,
        ),
      ],
      ownTeams: <SeasonXpEntry>[],
      hasTeam: false,
    );
  }
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Competitions tabs separate tournaments, monthly and annual standings, and Strongest Team: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final auth = _CompetitionPlayer();
        addTearDown(auth.dispose);
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              Provider<TournamentRepository>(
                create: (_) => _FixtureTournaments(),
              ),
              Provider<GamificationRepository>(
                create: (_) => _FixtureCompetition(),
              ),
              Provider<SeasonXpRepository>(create: (_) => _FixtureXp()),
            ],
            child: MaterialApp(
              locale: locale,
              theme: AppTheme.darkTheme,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: RepaintBoundary(key: captureKey, child: child!),
              ),
              home: const ChampionScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final ar = locale.languageCode == 'ar';
        expect(find.text('Aswan Fixture Cup'), findsOneWidget);
        await captureJourney(
          tester,
          captureKey,
          'competition-tournaments-$locale',
        );
        await tester.tap(find.text(ar ? 'ترتيب الفرق' : 'Rankings'));
        await tester.pumpAndSettle();
        expect(find.text('Monthly Fixture 1'), findsOneWidget);
        await captureJourney(tester, captureKey, 'competition-monthly-$locale');
        await tester.tap(find.text(ar ? 'الدوري الشهري' : 'Monthly league'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(ar ? 'XP الموسم' : 'Season XP').hitTestable().last,
        );
        await tester.pumpAndSettle();
        expect(find.text('Annual Fixture Team'), findsOneWidget);
        expect(find.text('Monthly Fixture 1'), findsNothing);
        await captureJourney(tester, captureKey, 'competition-annual-$locale');
        await tester.tap(find.text(ar ? 'أقوى فريق' : 'Strongest Team').first);
        await tester.pumpAndSettle();
        expect(find.byType(StrongestTeamTab), findsOneWidget);
        expect(
          find.text(ar ? 'أقوى فريق تجريبي' : 'Fixture Strongest Team'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('strongest-team-register')),
          findsNothing,
        );
        await captureJourney(
          tester,
          captureKey,
          'competition-strongest-$locale',
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
