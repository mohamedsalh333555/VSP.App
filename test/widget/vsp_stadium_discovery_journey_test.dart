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
import 'package:vsp_application/features/player/widgets/booking_type_modal.dart';
import 'package:vsp_application/features/player/widgets/stadium_details/stadium_pitch_conditions_tab.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/stadium_card.dart';

import 'vsp_journey_capture.dart';

class _FixtureAuth extends ChangeNotifier implements AuthProvider {
  @override
  UserModel? get userModel => null;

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
        // Keep catalogue coverage at 1.4x while its separately locked
        // shared card is reviewed for larger text. Test details 1.6x below.
        final captureKey = await _pumpFixture(tester, locale, scale: 1.4);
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
  addTearDown(auth.dispose);
  addTearDown(stadiums.dispose);
  final captureKey = GlobalKey();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<StadiumRepository>(create: (_) => _FixtureStadiumRepository()),
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<StadiumProvider>.value(value: stadiums),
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
  final ar = locale.languageCode == 'ar';
  await captureJourney(tester, captureKey, 'stadium-details-$locale-$suffix');
  final l10n = AppLocalizations.of(tester.element(details))!;
  await tester.tap(find.text(l10n.pitchConditions));
  await tester.pumpAndSettle();
  expect(find.byType(StadiumPitchConditionsTab), findsOneWidget);
  await tester.tap(find.text(ar ? 'احجز الآن' : 'Book Now'));
  await tester.pumpAndSettle();
  expect(find.byType(BookingTypeModal), findsOneWidget);
  await captureJourney(tester, captureKey, 'booking-types-$locale-$suffix');
  final challenge = find.text(ar ? 'مباراة تحدي فرق' : 'Team Challenge Match');
  await tester.ensureVisible(challenge);
  await tester.pumpAndSettle();
  expect(challenge.hitTestable(), findsOneWidget);
  await captureJourney(
    tester,
    captureKey,
    'booking-types-scrolled-$locale-$suffix',
  );
  expect(tester.takeException(), isNull);
}
