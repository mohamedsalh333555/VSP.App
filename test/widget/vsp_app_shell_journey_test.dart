import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/providers/stadium_provider.dart';
import 'package:vsp_application/core/repositories/chat_repository.dart';
import 'package:vsp_application/core/repositories/gamification_repository.dart';
import 'package:vsp_application/core/repositories/match_repository.dart';
import 'package:vsp_application/core/repositories/notification_repository.dart';
import 'package:vsp_application/core/repositories/season_xp_repository.dart';
import 'package:vsp_application/core/repositories/stadium_repository.dart';
import 'package:vsp_application/core/repositories/tournament_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/features/owner/screens/owner_bookings_screen.dart';
import 'package:vsp_application/features/owner/screens/owner_cup_screen.dart';
import 'package:vsp_application/features/owner/screens/owner_dashboard_screen.dart';
import 'package:vsp_application/features/owner/screens/owner_inbox_screen.dart';
import 'package:vsp_application/features/owner/screens/owner_main_screen.dart';
import 'package:vsp_application/features/owner/screens/owner_profile_screen.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/owner_today_pitch_schedule_card.dart';
import 'package:vsp_application/features/player/screens/bookings_screen.dart';
import 'package:vsp_application/features/player/screens/champion_screen.dart';
import 'package:vsp_application/features/player/screens/player_home_screen.dart';
import 'package:vsp_application/features/player/screens/profile_screen.dart';
import 'package:vsp_application/features/player/screens/team_dashboard_screen.dart';
import 'package:vsp_application/features/player/widgets/home/home_feed_content.dart';
import 'package:vsp_application/features/player/widgets/home/home_top_bar.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/vsp_bottom_nav_bar.dart';

import 'vsp_journey_capture.dart';

class _Account extends ChangeNotifier implements AuthProvider {
  _Account(this.isOwner);
  @override
  final bool isOwner;
  @override
  Null get currentUser => null;
  @override
  bool get isAuthenticated => false;
  @override
  bool get isPlayer => !isOwner;
  @override
  String get governorate => 'Aswan';
  @override
  Stream<void> get celebrationEvents => const Stream.empty();
  @override
  late final userModel = UserModel(
    uid: isOwner ? 'owner-ui-fixture' : 'player-ui-fixture',
    name: isOwner ? 'Fixture Owner' : 'Fixture Player',
    email: 'shell@example.invalid',
    role: isOwner ? 'owner' : 'player',
    governorate: governorate,
    position: 'FW',
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Bookings extends ChangeNotifier implements BookingProvider {
  @override
  List<Booking> get userBookings => const [];
  @override
  List<Booking> get upcomingBookings => const [];
  @override
  List<Booking> get historyBookings => const [];
  @override
  List<Booking> get pendingBookings => const [];
  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Stadiums extends ChangeNotifier implements StadiumProvider {
  _Stadiums(this.stadiums);
  @override
  final List<Stadium> stadiums;
  @override
  bool get isLoading => false;
  @override
  bool get isGeographicFallback => false;
  @override
  String? get errorMessage => null;
  @override
  Future<void> fetchStadiums({bool isRefresh = false}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Matches extends Fake implements MatchRepository {
  @override
  Stream<List<Booking>> getPublicMatches() => Stream.value([]);
}

class _Tournaments extends Fake implements TournamentRepository {
  @override
  Stream<List<Championship>> getChampionshipsStream({
    String? governorate,
    String? sportType,
    bool isOwner = false,
    String? ownerId,
  }) => Stream.value([]);
}

class _Notifications extends Fake implements NotificationRepository {
  @override
  Stream<int> getUnreadNotificationCount(String userId) => Stream.value(0);
}

class _Chat extends Fake implements ChatRepository {
  @override
  Stream<List<Map<String, dynamic>>> streamUserConversations(String userId) =>
      Stream.value([]);
}

class _StadiumReads extends Fake implements StadiumRepository {
  @override
  Stream<List<Stadium>> getOwnerStadiums(String ownerId) => Stream.value([]);
}

class _Ranks extends Fake implements GamificationRepository {
  @override
  Future<({String monthKey, List<MonthlyRankingEntry> teams})>
  getMonthlyCompetitiveRanking({
    String? monthKey,
    String? governorate,
    String? sport,
    int limit = 50,
    int offset = 0,
    bool throwOnError = false,
  }) async => (monthKey: '2027-01', teams: <MonthlyRankingEntry>[]);
  @override
  Future<List<StrongestTeamEvent>> getStrongestTeamEvents({
    String? governorate,
    bool throwOnError = false,
  }) async => [];
}

class _Season extends SeasonXpRepository {
  @override
  Future<SeasonXpBoardData> load({
    required String governorate,
    required String sport,
    required Set<String> ownIds,
  }) async => (
    year: 2027,
    hasTeam: false,
    leaders: <SeasonXpEntry>[],
    ownTeams: <SeasonXpEntry>[],
  );
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final owner in [false, true]) {
      testWidgets('Real main tabs and shortcuts: $locale owner=$owner', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({
          if (!owner) 'player_last_selected_tab': 3,
        });
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final auth = _Account(owner);
        final bookings = _Bookings();
        final stadiums = _Stadiums([
          if (owner)
            Stadium(
              id: 'fixture-stadium',
              name: 'Aswan Fixture Stadium',
              imageUrl: '',
              location: 'Aswan',
              area: 'Aswan',
              type: 'Football',
              size: '5 vs 5',
              baths: 1,
              cafeteria: 0,
              playersPerTeam: 5,
              totalFieldCapacity: 10,
              openingTime: '08:00',
              closingTime: '22:00',
              pricePerHour: 150,
            ),
        ]);
        addTearDown(auth.dispose);
        addTearDown(bookings.dispose);
        addTearDown(stadiums.dispose);
        final capture = GlobalKey();
        final root = owner
            ? OwnerMainScreen(key: ownerMainScreenKey)
            : PlayerHomeScreen(key: playerHomeScreenKey);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<BookingProvider>.value(value: bookings),
              ChangeNotifierProvider<StadiumProvider>.value(value: stadiums),
              Provider<ChatRepository>(create: (_) => _Chat()),
              Provider<StadiumRepository>(create: (_) => _StadiumReads()),
              Provider<NotificationRepository>(create: (_) => _Notifications()),
              Provider<MatchRepository>(create: (_) => _Matches()),
              Provider<TournamentRepository>(create: (_) => _Tournaments()),
              Provider<GamificationRepository>(create: (_) => _Ranks()),
              Provider<SeasonXpRepository>(create: (_) => _Season()),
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
              home: root,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final nav = find.byType(VspBottomNavBar);
        final shell = find.byType(root.runtimeType);
        final stack = find
            .descendant(of: shell, matching: find.byType(IndexedStack))
            .first;
        final l10n = AppLocalizations.of(tester.element(nav))!;
        final pages = owner
            ? [
                OwnerDashboardScreen,
                OwnerCupScreen,
                OwnerInboxScreen,
                OwnerBookingsScreen,
                OwnerProfileScreen,
              ]
            : [
                HomeFeedContent,
                TeamDashboardScreen,
                ChampionScreen,
                BookingsScreen,
                ProfileScreen,
              ];
        final prefs = await SharedPreferences.getInstance();

        void checkTab(int index) {
          expect(tester.widget<VspBottomNavBar>(nav).selectedIndex, index);
          final indexed = tester.widget<IndexedStack>(stack);
          expect(indexed.index, index);
          expect(indexed.children[index].runtimeType, pages[index]);
          expect(tester.takeException(), isNull);
        }

        Future<void> tapTab(int index) async {
          final labels = tester.widget<VspBottomNavBar>(nav).items;
          final item = find.descendant(
            of: nav,
            matching: find.text(labels[index].label),
          );
          expect(item.hitTestable(), findsOneWidget);
          await tester.tap(item);
          await tester.pumpAndSettle();
          checkTab(index);
          if (!owner) expect(prefs.getInt('player_last_selected_tab'), index);
        }

        checkTab(owner ? 0 : 3);
        for (final index in [0, 1, 2, 3, 4, 0]) {
          await tapTab(index);
          if (index == 2) {
            await captureJourney(
              tester,
              capture,
              'shell-middle-$locale-owner-$owner',
            );
          }
        }

        if (owner) {
          final all = find.descendant(
            of: find.byType(OwnerTodayPitchScheduleCard),
            matching: find.text(
              locale.languageCode == 'ar' ? 'عرض الكل' : 'View All',
            ),
          );
          await tester.ensureVisible(all);
          await tester.pumpAndSettle();
          await tester.tap(all);
          await tester.pumpAndSettle();
          checkTab(3);
        } else {
          final avatar = find
              .descendant(
                of: find.byType(HomeTopBar),
                matching: find.byIcon(Iconsax.user_copy),
              )
              .first;
          await tester.tap(avatar);
          await tester.pumpAndSettle();
          checkTab(4);
          expect(prefs.getInt('player_last_selected_tab'), 4);
          await tapTab(3);
          await tester.tap(find.text(l10n.exploreStadiums));
          await tester.pumpAndSettle();
          checkTab(0);
          expect(prefs.getInt('player_last_selected_tab'), 0);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      });
    }
  }
}
