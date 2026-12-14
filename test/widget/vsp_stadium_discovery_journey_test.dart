import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/stadium_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/all_stadiums_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/stadium_card.dart';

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

void main() {
  setUpAll(() async {
    for (final family in ['Tajawal', 'Poppins']) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        final bytes = File(
          'assets/fonts/$family-$weight.ttf',
        ).readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  });

  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets('Stadium discovery opens sorting and applies search: $locale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = _FixtureAuth();
      final stadiums = _FixtureStadiums();
      addTearDown(auth.dispose);
      addTearDown(stadiums.dispose);
      final ar = locale.languageCode == 'ar';
      await tester.pumpWidget(
        MultiProvider(
          providers: [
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
              ).copyWith(textScaler: const TextScaler.linear(1.4)),
              child: child!,
            ),
            home: const AllStadiumsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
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
    });
  }
}
