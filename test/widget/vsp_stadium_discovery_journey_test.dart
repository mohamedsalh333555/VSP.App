import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/stadium_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/repositories/stadium_repository.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/all_stadiums_screen.dart';
import 'package:vsp_application/features/player/screens/stadium_details_screen.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/features/player/screens/booking_confirmation_screen.dart';
import 'package:vsp_application/features/player/screens/challenge_select_team_screen.dart';
import 'package:vsp_application/features/player/widgets/stadium_details/stadium_pitch_conditions_tab.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/stadium_card.dart';

import 'vsp_journey_capture.dart';

class _FixtureAuth extends ChangeNotifier implements AuthProvider {
  @override
  UserModel? get userModel => null;

  @override
  Null get currentUser => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureBookings extends ChangeNotifier implements BookingProvider {
  BookingDraft? draft;

  @override
  void setDraft(BookingDraft value) => draft = value;

  @override
  Stream<List<Booking>> getBookingsForStadium(
    String stadiumId,
    DateTime date,
  ) => Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureStadiums extends ChangeNotifier implements StadiumProvider {
  @override
  final stadiums = [
    _stadium('west', 'Aswan West Community Pitch', 320),
    _stadium('east', 'Aswan East Community Pitch', 150),
  ];

  static Stadium _stadium(String id, String name, double price) => Stadium(
    id: id,
    name: name,
    imageUrl: '',
    location: 'Aswan',
    governorate: 'Aswan',
    isVerified: true,
    type: 'Football',
    size: '5 vs 5',
    baths: 1,
    cafeteria: 0,
    playersPerTeam: 5,
    totalFieldCapacity: 10,
    area: 'Aswan',
    pricePerHour: price,
  );

  @override
  bool get isLoading => false;

  @override
  Future<void> fetchStadiums({bool isRefresh = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureStadiumRepository extends StadiumRepository {
  @override
  Stream<List<Map<String, dynamic>>> streamStadiumRaw(String stadiumId) =>
      Stream.value(const []);
}

void main() {
  setUpAll(loadJourneyFonts);

  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Stadium search to details, policies, booking options and back: $locale',
      (tester) async {
        final captureKey = await _pumpFixture(tester, locale, scale: 1.6);
        final ar = locale.languageCode == 'ar';
        final cards = find.byType(StadiumCard);
        expect(tester.widget<StadiumCard>(cards.first).stadium.id, 'west');
        await tester.tap(
          find.byTooltip(ar ? 'تصفية الملاعب' : 'Filter stadiums'),
        );
        await tester.pumpAndSettle();
        final price = find.text(ar ? 'الأقل سعراً' : 'Lowest Price');
        await tester.ensureVisible(price);
        await tester.tap(price);
        await tester.pumpAndSettle();
        final apply = find.text(ar ? 'تطبيق الفلترة' : 'Apply Filters');
        await tester.ensureVisible(apply);
        await tester.tap(apply);
        await tester.pumpAndSettle();
        expect(tester.widget<StadiumCard>(cards.first).stadium.id, 'east');
        final search = find.byType(TextField);
        await tester.enterText(search, 'West');
        await tester.pumpAndSettle();
        expect(cards, findsOneWidget);
        expect(tester.widget<StadiumCard>(cards.first).stadium.id, 'west');
        await tester.tap(cards.first);
        await tester.pumpAndSettle();
        final details = find.byType(StadiumDetailsScreen);
        expect(details, findsOneWidget);
        expect(tester.widget<StadiumDetailsScreen>(details).stadium.id, 'west');

        expect(tester.takeException(), isNull);
        await _checkDetailsAndBookingOptions(
          tester,
          locale,
          captureKey,
          'catalogue',
        );
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.pop();
        await tester.pumpAndSettle();
        expect(details, findsOneWidget);
        navigator.pop();
        await tester.pumpAndSettle();
        expect(cards, findsOneWidget);
        expect(tester.widget<StadiumCard>(cards.first).stadium.id, 'west');
      },
    );
    testWidgets('Stadium details and booking options at large text: $locale', (
      tester,
    ) async {
      final captureKey = await _pumpFixture(
        tester,
        locale,
        scale: 1.6,
        detailsOnly: true,
      );
      expect(tester.takeException(), isNull);
      await _checkDetailsAndBookingOptions(tester, locale, captureKey, 'large');
    });
  }
}

Future<GlobalKey> _pumpFixture(
  WidgetTester tester,
  Locale locale, {
  required double scale,
  bool detailsOnly = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final auth = _FixtureAuth();
  final stadiums = _FixtureStadiums();
  final bookings = _FixtureBookings();
  addTearDown(bookings.dispose);
  addTearDown(auth.dispose);
  addTearDown(stadiums.dispose);
  final captureKey = GlobalKey();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<StadiumRepository>(create: (_) => _FixtureStadiumRepository()),
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<StadiumProvider>.value(value: stadiums),
        ChangeNotifierProvider<BookingProvider>.value(value: bookings),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: RepaintBoundary(key: captureKey, child: child!),
        ),
        home: detailsOnly
            ? StadiumDetailsScreen(stadium: stadiums.stadiums.first)
            : const AllStadiumsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return captureKey;
}

Future<void> _checkDetailsAndBookingOptions(
  WidgetTester tester,
  Locale locale,
  GlobalKey captureKey,
  String suffix,
) async {
  final details = find.byType(StadiumDetailsScreen);
  await captureJourney(tester, captureKey, 'stadium-details-$locale-$suffix');
  final l10n = AppLocalizations.of(tester.element(details))!;
  await tester.tap(find.text(l10n.pitchConditions));
  await tester.pumpAndSettle();
  expect(find.byType(StadiumPitchConditionsTab), findsOneWidget);
  final stadiumId = tester.widget<StadiumDetailsScreen>(details).stadium.id;
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  for (final (key, type) in [
    ('stadium-choose-time', 'Personal'),
    ('stadium-private-booking', 'OpenJoin'),
  ]) {
    final button = find.byKey(ValueKey(key));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    final page = find.byType(BookingConfirmationScreen);
    expect(page, findsOneWidget);
    final booking = tester.widget<BookingConfirmationScreen>(page);
    expect(booking.bookingType, type);
    expect(booking.stadium.id, stadiumId);
    navigator.pop();
    await tester.pumpAndSettle();
  }
  final challenge = find.byKey(const ValueKey('stadium-team-challenge'));
  expect(challenge.hitTestable(), findsOneWidget);
  await tester.tap(challenge);
  await tester.pumpAndSettle();
  final challengePage = find.byType(ChallengeSelectTeamScreen);
  expect(challengePage, findsOneWidget);
  expect(
    tester.widget<ChallengeSelectTeamScreen>(challengePage).stadium.id,
    stadiumId,
  );
  expect(tester.takeException(), isNull);
}
