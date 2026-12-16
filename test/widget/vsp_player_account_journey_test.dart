import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/stadium_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/faq_and_support_screen.dart';
import 'package:vsp_application/features/player/screens/profile_screen.dart';
import 'package:vsp_application/features/player/screens/profile_subscreens/edit_profile_screen.dart';
import 'package:vsp_application/features/player/screens/profile_subscreens/favorites_screen.dart';
import 'package:vsp_application/features/player/screens/stadium_details_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/stadium_card.dart';
import 'package:vsp_application/shared/widgets/vsp_back_button.dart';

import 'vsp_journey_capture.dart';

class _Account extends ChangeNotifier implements AuthProvider {
  @override
  User? get currentUser => null;

  @override
  bool get isOwner => false;

  @override
  bool get isPlayer => true;

  @override
  UserModel userModel = UserModel(
    uid: 'fixture-player',
    name: 'Fixture Player',
    email: 'player@example.invalid',
    role: 'player',
    phone: '01000000000',
    governorate: 'Aswan',
    position: 'ST',
    favoriteStadiums: const ['fixture-pitch'],
  );

  void refresh() => notifyListeners();

  @override
  Future<void> toggleFavoriteStadium(String stadiumId) async {
    expect(userModel.favoriteStadiums, [stadiumId]);
    userModel = userModel.copyWith(favoriteStadiums: const []);
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _WritableAccount extends _Account {
  int saveCalls = 0;
  @override
  final currentUser = const User(
    id: 'fixture-player',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2000-01-01',
  );
  @override
  Future<bool> updateProfile(Map<String, dynamic> data) async {
    saveCalls++;
    throw StateError('private fixture implementation exception');
  }


}

Widget _profileHarness(AuthProvider auth, Locale locale, Widget screen) =>
    ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.darkTheme,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: screen,
      ),
    );

class _Stadiums extends Fake implements StadiumRepository {
  int reads = 0;
  final pitch = Stadium(
    id: 'fixture-pitch',
    name: 'Aswan Fixture Pitch',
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
    pricePerHour: 150,
  );

  @override
  Future<List<Stadium>> getStadiumsByIds(List<String> ids) async {
    expect(ids, [pitch.id]);
    return ++reads == 1 ? [] : [pitch];
  }

  @override
  Stream<List<Map<String, dynamic>>> streamStadiumRaw(String stadiumId) {
    expect(stadiumId, pitch.id);
    return Stream.value(const []);
  }
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'field errors are inline and save failure keeps details: $locale',
      (tester) async {
        final account = _WritableAccount();
        addTearDown(account.dispose);
        await tester.pumpWidget(
          _profileHarness(account, locale, const EditProfileScreen()),
        );
        final labels = AppLocalizations.of(
          tester.element(find.byType(EditProfileScreen)),
        )!;
        final name = find.byType(TextField).at(0);
        final save = find.text(labels.saveChanges);
        await tester.enterText(name, '');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.text(labels.nameEmptyError), findsOneWidget);
        expect(account.saveCalls, 0);
        await tester.pump(const Duration(milliseconds: 1600));

        await tester.ensureVisible(name);
        await tester.enterText(name, 'Retry fixture');
        tester.testTextInput.hide();
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(account.saveCalls, 1);
        expect(find.text('Retry fixture'), findsOneWidget);
        expect(find.text(labels.profileUpdateFailed), findsOneWidget);
        expect(
          find.textContaining('private fixture implementation exception'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Player account opens editor, help and saved stadiums: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final account = _Account();
        final stadiums = _Stadiums();
        final scale = ValueNotifier(1.6);
        addTearDown(account.dispose);
        addTearDown(scale.dispose);
        final capture = GlobalKey();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: account),
              Provider<StadiumRepository>.value(value: stadiums),
            ],
            child: MaterialApp(
              locale: locale,
              theme: AppTheme.darkTheme,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => ValueListenableBuilder<double>(
                valueListenable: scale,
                builder: (context, size, _) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(size)),
                  child: RepaintBoundary(key: capture, child: child!),
                ),
              ),
              home: const ProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l10n = AppLocalizations.of(
          tester.element(find.byType(ProfileScreen)),
        )!;
        final ar = locale.languageCode == 'ar';

        Future<void> tapVisible(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          expect(finder.hitTestable(), findsOneWidget);
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        Future<void> back() async {
          await tester.tap(find.byType(VSPBackButton).first);
          await tester.pumpAndSettle();
        }

        await tapVisible(find.text(l10n.editProfile));
        expect(find.byType(EditProfileScreen), findsOneWidget);
        await captureJourney(tester, capture, 'player-account-edit-$locale');
        final nameField = find.byType(TextField).first;
        await tapVisible(nameField);
        await tester.enterText(nameField, 'Unsaved Fixture Player');
        tester.testTextInput.hide();
        await tester.pumpAndSettle();
        final positions = find.byType(DropdownButton<String>);
        await tapVisible(positions);
        final other = find.textContaining('GK -').last;
        await tapVisible(other);
        expect(tester.widget<DropdownButton<String>>(positions).value, 'GK');
        expect(account.userModel.position, 'ST');
        await back();
        expect(find.text('Fixture Player'), findsWidgets);

        await tapVisible(find.text(l10n.helpCenter));
        expect(find.byType(FAQAndSupportScreen), findsOneWidget);
        await captureJourney(tester, capture, 'player-help-$locale');
        final question = find.text(l10n.faq1_q);
        await tapVisible(question);
        expect(find.text(l10n.faq1_a), findsOneWidget);
        await tapVisible(question);
        expect(find.text(l10n.faq1_a), findsNothing);
        await back();

        await tapVisible(find.text(l10n.favoriteStadiums));
        expect(find.byType(FavoritesScreen), findsOneWidget);
        expect(stadiums.reads, 1);
        account.refresh();
        await tester.pumpAndSettle();
        expect(stadiums.reads, 1);
        expect(
          find.text(
            ar ? 'الملاعب المفضلة غير متاحة' : 'Favorite stadiums unavailable',
          ),
          findsOneWidget,
        );
        await captureJourney(
          tester,
          capture,
          'player-favorites-unavailable-$locale',
        );

        await tapVisible(find.text(ar ? 'إعادة المحاولة' : 'Try again'));
        expect(stadiums.reads, 2);
        await captureJourney(
          tester,
          capture,
          'player-favorites-loaded-$locale',
        );
        await tapVisible(find.byType(StadiumCard));
        expect(
          tester
              .widget<StadiumDetailsScreen>(find.byType(StadiumDetailsScreen))
              .stadium
              .id,
          stadiums.pitch.id,
        );
        final remove = find.byTooltip(
          ar ? 'إزالة من المفضلة' : 'Remove from favorites',
        );
        await tapVisible(remove);
        expect(account.userModel.favoriteStadiums, isEmpty);
        await back();
        expect(
          find.text(ar ? 'لا توجد ملاعب مفضلة بعد' : 'No Favorites Yet'),
          findsOneWidget,
        );
        expect(find.byType(StadiumCard), findsNothing);
        expect(stadiums.reads, 2);
        await back();
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
