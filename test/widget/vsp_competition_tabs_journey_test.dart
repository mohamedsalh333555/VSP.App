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
import 'package:vsp_application/core/utils/app_date_formatter.dart';
import 'package:vsp_application/features/owner/screens/tournament_brackets_screen.dart';
import 'package:vsp_application/features/player/screens/championship_details_screen.dart';
import 'package:vsp_application/features/player/widgets/championship_details/championship_details_header.dart';
import 'package:vsp_application/shared/widgets/vsp_back_button.dart';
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
  _FixtureTournaments();
  int matchSubscriptions = 0;
  static final start = DateTime.now().add(const Duration(days: 5));
  late final item = Championship(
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
  );

  @override
  Stream<Championship?> getSingleChampionshipStream(String championshipId) =>
      Stream.value(item.copyWith(status: 'ongoing'));

  @override
  Stream<List<TournamentMatch>> getTournamentMatches(String championshipId) {
    expect(championshipId, item.id);
    if (++matchSubscriptions == 2) {
      return Stream.error(StateError('synthetic read error'));
    }
    return Stream.value([
      TournamentMatch(
        id: 'semi-fixture',
        championshipId: item.id,
        roundIndex: 1,
        matchIndex: 0,
        homeTeamId: 'fixture-team',
        homeTeamName: 'Fixture Falcons',
        awayTeamId: 'fixture-rivals',
        awayTeamName: 'Fixture Rivals',
        scheduledTime: start,
      ),
      TournamentMatch(
        id: 'final-fixture',
        championshipId: item.id,
        roundIndex: 0,
        matchIndex: 0,
      ),
    ]);
  }

  @override
  Stream<List<Championship>> getChampionshipsStream({
    String? governorate,
    String? sportType,
    bool isOwner = false,
    String? ownerId,
  }) {
    expect(governorate, 'Aswan');
    return Stream.value([item]);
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
        final tournaments = _FixtureTournaments();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              Provider<TournamentRepository>(create: (_) => tournaments),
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
        await tester.tap(find.text('Aswan Fixture Cup'));
        await tester.pumpAndSettle();
        expect(find.byType(ChampionshipDetailsScreen), findsOneWidget);
        final l10n = AppLocalizations.of(
          tester.element(find.byType(ChampionshipDetailsScreen)),
        )!;
        expect(
          tester
              .widget<ChampionshipDetailsHeader>(
                find.byType(ChampionshipDetailsHeader),
              )
              .startDateDisplay,
          AppDateFormatter.formatDayMonth(
            _FixtureTournaments.start,
            locale.languageCode,
          ),
        );
        expect(find.text('Fixture Falcons'), findsOneWidget);
        await captureJourney(tester, captureKey, 'competition-details-$locale');
        await tester.ensureVisible(find.text('Fixture Falcons'));
        await tester.pumpAndSettle();
        expect(find.text('Fixture Falcons').hitTestable(), findsOneWidget);

        await tester.tap(find.text(ar ? 'القواعد' : 'Rules'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(ar ? 'المباريات' : 'Games'));
        await tester.pumpAndSettle();
        expect(find.text('Fixture Falcons'), findsOneWidget);
        expect(tournaments.matchSubscriptions, 1);

        final bracketAction = find.text(
          ar ? 'عرض جدول البطولة' : 'View bracket',
        );
        await tester.ensureVisible(bracketAction);
        await tester.pumpAndSettle();
        await tester.tap(bracketAction);
        await tester.pumpAndSettle();
        expect(find.byType(TournamentBracketsScreen), findsOneWidget);
        expect(
          find.text(ar ? 'تعذّر تحميل المباريات' : 'Could not load matches'),
          findsOneWidget,
        );
        await tester.tap(find.text(ar ? 'إعادة المحاولة' : 'Try again'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.semiFinalRound));
        await tester.pumpAndSettle();
        expect(find.text('Fixture Falcons vs Fixture Rivals'), findsOneWidget);
        expect(tournaments.matchSubscriptions, 3);
        expect(
          find.byTooltip(ar ? 'تسجيل النتيجة' : 'Enter Score'),
          findsNothing,
        );
        await captureJourney(
          tester,
          captureKey,
          'competition-brackets-$locale',
        );
        await tester.tap(find.text(l10n.finalRound));
        await tester.pumpAndSettle();
        expect(
          find.text('Fixture Falcons vs Fixture Rivals').hitTestable(),
          findsNothing,
        );
        await tester.tap(find.byType(VSPBackButton));
        await tester.pumpAndSettle();
        expect(find.byType(ChampionshipDetailsScreen), findsOneWidget);
        expect(find.text('Fixture Falcons'), findsOneWidget);
        await tester.tap(find.byType(VSPBackButton));
        await tester.pumpAndSettle();
        expect(find.text('Aswan Fixture Cup'), findsOneWidget);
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
