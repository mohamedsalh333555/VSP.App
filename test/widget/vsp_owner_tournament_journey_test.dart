import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/tournament_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/screens/owner_tournament_dashboard_screen.dart';
import 'package:vsp_application/features/owner/screens/tournament_brackets_screen.dart';
import 'package:vsp_application/features/owner/widgets/brackets/tournament_match_card.dart';
import 'package:vsp_application/features/owner/widgets/tournament/cups/owner_cup_card.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/vsp_back_button.dart';

import 'vsp_journey_capture.dart';

class _Owner extends ChangeNotifier implements AuthProvider {
  @override
  Null get currentUser => null;

  @override
  final userModel = UserModel(
    uid: 'fixture-owner',
    name: 'Fixture Owner',
    email: 'owner@example.invalid',
    role: 'owner',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CupReads extends Fake implements TournamentRepository {
  final updates = StreamController<List<Map<String, dynamic>>>.broadcast();
  final staleTeams = Completer<List<Team>>();
  final start = DateTime.now().add(const Duration(days: 1));
  int teamReads = 0;
  int matchReads = 0;

  Future<void> dispose() async {
    await updates.close();
  }

  late final cup = Championship(
    id: 'fixture-cup',
    name: 'Aswan Community Football Challenge Cup',
    ownerId: 'fixture-owner',
    governorate: 'Aswan',
    type: 'Cup',
    sportType: 'Football',
    startDate: start,
    endDate: start.add(const Duration(days: 8)),
    logoUrl: '',
    entryFee: 125,
    grandPrize: 1000,
    maxTeams: 8,
    joinedTeams: const ['stale'],
    isApproved: true,
    creationFeePaid: true,
    status: 'open',
    registrationLockedAt: start,
  );

  Team team(String id, String name) => Team(
    id: id,
    name: name,
    captainName: 'Fixture Captain',
    captainImageUrl: '',
    date: start.toIso8601String(),
    stadium: 'Fixture Pitch',
    pricePerPerson: 0,
    currentPlayers: 5,
    maxPlayers: 5,
  );

  @override
  Stream<List<Map<String, dynamic>>> streamChampionshipRaw(
    String championshipId,
  ) {
    expect(championshipId, cup.id);
    return updates.stream;
  }

  @override
  Future<List<Team>> getTeamsByIds(List<String> ids) async {
    teamReads++;
    if (ids.single == 'stale') return staleTeams.future;
    expect(ids.single, 'fresh');
    return teamReads == 2 ? [] : [team('fresh', 'Fixture Aswan Falcons')];
  }

  @override
  Stream<List<TournamentMatch>> getTournamentMatches(String championshipId) {
    expect(championshipId, cup.id);
    matchReads++;
    return Stream.value([
      TournamentMatch(
        id: 'fixture-final',
        championshipId: cup.id,
        roundIndex: 0,
        matchIndex: 0,
        homeTeamId: 'fresh',
        homeTeamName: 'Fixture Aswan Falcons',
        awayTeamId: 'rivals',
        awayTeamName: 'Fixture Rivals',
        scheduledTime: start,
      ),
    ]);
  }
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Owner cup opens live roster and fixture editor safely: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final auth = _Owner();
        final reads = _CupReads();
        addTearDown(auth.dispose);
        addTearDown(reads.dispose);
        final capture = GlobalKey();
        final ar = locale.languageCode == 'ar';
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              Provider<TournamentRepository>.value(value: reads),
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
                child: RepaintBoundary(key: capture, child: child!),
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: OwnerCupCard(tournament: reads.cup),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(reads.cup.name));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(OwnerTournamentDashboardScreen), findsOneWidget);
        expect(reads.teamReads, 1);

        reads.updates.add([
          {
            ...reads.cup.toMap(),
            'joined_teams': ['fresh'],
            'joinedTeams': ['fresh'],
            'paid_teams': ['fresh'],
            'paidTeams': ['fresh'],
          },
        ]);
        await tester.pumpAndSettle();
        reads.staleTeams.complete([reads.team('stale', 'Stale Fixture Team')]);
        await tester.pumpAndSettle();
        expect(
          find.text(ar ? 'التسجيل مغلق' : 'Registration locked'),
          findsOneWidget,
        );
        expect(reads.teamReads, 2);
        expect(find.text('Stale Fixture Team'), findsNothing);
        await captureJourney(
          tester,
          capture,
          'owner-tournament-overview-$locale',
        );

        final scroll = find
            .descendant(
              of: find.byType(OwnerTournamentDashboardScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        final retry = find.text(ar ? 'إعادة المحاولة' : 'Try again');
        await tester.scrollUntilVisible(retry, 100, scrollable: scroll);
        await tester.pumpAndSettle();
        expect(
          find.text(ar ? 'تعذّر تحميل الفرق' : 'Could not load teams'),
          findsOneWidget,
        );
        await tester.tap(retry);
        await tester.pumpAndSettle();
        expect(reads.teamReads, 3);
        final roster = find.text('Fixture Aswan Falcons');
        await tester.scrollUntilVisible(roster, 120, scrollable: scroll);
        await tester.pumpAndSettle();
        expect(roster.hitTestable(), findsOneWidget);
        expect(tester.getSize(roster).width, greaterThan(140));
        await captureJourney(
          tester,
          capture,
          'owner-tournament-roster-$locale',
        );

        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        expect(
          find.text(ar ? 'تعديل البطولة' : 'Edit Tournament'),
          findsOneWidget,
        );
        expect(
          find.text(ar ? 'حذف البطولة' : 'Delete Tournament'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();

        final fixtures = find.text(
          ar ? 'مراجعة جدول المباريات' : 'Review fixtures',
        );
        expect(fixtures.hitTestable(), findsOneWidget);
        await tester.tap(fixtures);
        await tester.pumpAndSettle();
        expect(find.byType(TournamentBracketsScreen), findsOneWidget);
        expect(reads.matchReads, 1);
        await captureJourney(
          tester,
          capture,
          'owner-tournament-fixtures-$locale',
        );

        final schedule = find.descendant(
          of: find.byType(TournamentMatchCard),
          matching: find.byIcon(Iconsax.calendar_1_copy),
        );
        final fixtureScroll = find
            .descendant(
              of: find.byType(TournamentBracketsScreen),
              matching: find.byType(Scrollable),
            )
            .last;
        await tester.scrollUntilVisible(
          schedule,
          100,
          scrollable: fixtureScroll,
        );
        await tester.pumpAndSettle();
        await tester.tap(schedule);
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
        expect(reads.matchReads, 1);
        await tester.tap(find.byType(VSPBackButton).first);
        await tester.pumpAndSettle();
        expect(find.byType(OwnerTournamentDashboardScreen), findsOneWidget);
        await tester.tap(find.byType(VSPBackButton).first);
        await tester.pumpAndSettle();
        expect(find.byType(OwnerCupCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
