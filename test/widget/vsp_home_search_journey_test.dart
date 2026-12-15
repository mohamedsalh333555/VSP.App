import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/notification_repository.dart';
import 'package:vsp_application/core/repositories/search_repository.dart';
import 'package:vsp_application/core/repositories/stadium_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/global_search_screen.dart';
import 'package:vsp_application/features/player/screens/stadium_details_screen.dart';
import 'package:vsp_application/features/player/widgets/home/home_top_bar.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _FixturePlayer extends ChangeNotifier implements AuthProvider {
  @override
  final userModel = UserModel(
    uid: 'home-fixture-player',
    email: 'player@example.invalid',
    role: 'player',
    name: 'Fixture Player',
    position: 'ST',
    governorate: 'Aswan',
  );

  @override
  Null get currentUser => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnreadFixture extends NotificationRepository {
  @override
  Stream<int> getUnreadNotificationCount(String userId) => Stream.value(0);
}

class _SearchFixture implements SearchRepository {
  _SearchFixture(this.stadium);
  final Stadium stadium;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Map<String, List<dynamic>>> globalUnifiedSearch(String query) async {
    return {
      'stadiums': <Stadium>[if (query.toLowerCase() == 'aswan') stadium],
      'teams': <Team>[],
      'championships': <Championship>[],
    };
  }
}

class _DetailsFixture extends StadiumRepository {
  @override
  Stream<List<Map<String, dynamic>>> streamStadiumRaw(String stadiumId) =>
      const Stream.empty();
}

void main() {
  setUpAll(loadJourneyFonts);

  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Player home search opens a stadium result and returns: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final auth = _FixturePlayer();
        addTearDown(auth.dispose);
        final stadium = Stadium(
          id: 'home-search-stadium',
          name: 'Aswan Community Pitch',
          location: 'Aswan',
          governorate: 'Aswan',
          imageUrl: '',
          type: 'Football',
          size: '5 vs 5',
          isVerified: true,
          baths: 1,
          cafeteria: 0,
          playersPerTeam: 5,
          totalFieldCapacity: 10,
          area: 'Aswan',
          pricePerHour: 180,
        );
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              Provider<NotificationRepository>(create: (_) => _UnreadFixture()),
              Provider<SearchRepository>(
                create: (_) => _SearchFixture(stadium),
              ),
              Provider<StadiumRepository>(create: (_) => _DetailsFixture()),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: RepaintBoundary(key: captureKey, child: child!),
              ),
              home: Scaffold(body: HomeTopBar(onNavigate: (_, {arguments}) {})),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final topBar = find.byType(HomeTopBar);
        final labels = AppLocalizations.of(tester.element(topBar))!;
        await tester.tap(find.text(labels.searchStadiums));
        await tester.pumpAndSettle();
        expect(find.byType(GlobalSearchScreen), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Aswan');
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pumpAndSettle();
        final result = find.text(stadium.name);
        expect(result.hitTestable(), findsOneWidget);
        await captureJourney(tester, captureKey, 'player-home-search-$locale');
        await tester.tap(result);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<StadiumDetailsScreen>(find.byType(StadiumDetailsScreen))
              .stadium
              .id,
          stadium.id,
        );
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.pop();
        await tester.pumpAndSettle();
        expect(result, findsOneWidget);
        navigator.pop();
        await tester.pumpAndSettle();
        expect(topBar, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
