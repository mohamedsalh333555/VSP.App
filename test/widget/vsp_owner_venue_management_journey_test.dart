import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/stadium_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/screens/add_stadium_wizard.dart';
import 'package:vsp_application/features/owner/screens/owner_account_management_screen.dart';
import 'package:vsp_application/features/owner/screens/owner_profile_screen.dart';
import 'package:vsp_application/features/owner/widgets/add_stadium/add_stadium_step1_details.dart';
import 'package:vsp_application/features/owner/widgets/add_stadium/add_stadium_step2_features.dart';
import 'package:vsp_application/features/owner/widgets/add_stadium/add_stadium_step3_images.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/stadium_card.dart';

import 'vsp_journey_capture.dart';

class _VenueOwner extends ChangeNotifier implements AuthProvider {
  @override
  final currentUser = const User(
    id: 'fixture-owner',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2000-01-01',
  );

  @override
  final userModel = UserModel(
    uid: 'fixture-owner',
    email: 'owner@example.invalid',
    role: 'owner',
    name: 'Fixture Venue Owner',
    isIdentityVerified: true,
    governorate: 'Aswan',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OneVenue extends StadiumRepository {
  static const name = 'Aswan Fixture Venue';
  final venue = Stadium(
    id: 'venue-fixture',
    name: name,
    location: 'Aswan',
    governorate: 'Aswan',
    ownerId: 'fixture-owner',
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
  int reads = 0;

  @override
  Stream<List<Stadium>> getOwnerStadiums(String ownerId) {
    expect(ownerId, 'fixture-owner');
    return Stream.value([venue]);
  }

  @override
  Future<Map<String, dynamic>?> getStadiumSnapshot(String stadiumId) async {
    expect(stadiumId, venue.id);
    reads++;
    return {
      'name': name,
      'location': 'Aswan',
      'price_per_hour': 180,
      'players_per_team': 5,
      'needs_deposit': false,
      'deposit_amount': 0,
      'images': [],
      'features': {
        'sportType': 'Football',
        'stadiumPhone': '01000000000',
        'bathOption': 'Available',
        'cafeteria': false,
        'workingHours': {'start': '09:00 AM', 'end': '07:00 PM'},
      },
    };
  }

  @override
  Future<bool> updateStadium(
    String stadiumId,
    Map<String, dynamic> data,
  ) async {
    fail('The visual fixture must not save stadium data.');
  }
}

void main() {
  setUpAll(loadJourneyFonts);

  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Owner profile opens existing venue steps without saving: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final owner = _VenueOwner();
        addTearDown(owner.dispose);
        final stadiums = _OneVenue();
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: owner),
              Provider<StadiumRepository>.value(value: stadiums),
            ],
            child: MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: RepaintBoundary(key: captureKey, child: child!),
              ),
              home: const OwnerProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final ar = locale.languageCode == 'ar';
        final labels = AppLocalizations.of(
          tester.element(find.byType(OwnerProfileScreen)),
        )!;
        final accountRow = find
            .text(ar ? 'بيانات المالك والمنشأة' : labels.profileAccountLabel)
            .hitTestable()
            .last;
        await tester.tap(accountRow);
        await tester.pumpAndSettle();
        expect(find.byType(OwnerAccountManagementScreen), findsOneWidget);
        await captureJourney(
          tester,
          captureKey,
          'owner-account-venues-$locale',
        );

        await tester.tap(find.byType(StadiumCard));
        await tester.pumpAndSettle();
        final wizard = find.byType(AddStadiumWizard);
        expect(
          tester.widget<AddStadiumWizard>(wizard).stadiumId,
          stadiums.venue.id,
        );
        expect(stadiums.reads, 1);
        expect(find.text(ar ? 'تعديل الملعب' : 'Edit Stadium'), findsOneWidget);
        expect(find.byType(AddStadiumStep1Details), findsOneWidget);
        expect(find.widgetWithText(TextField, _OneVenue.name), findsOneWidget);
        await captureJourney(tester, captureKey, 'owner-venue-edit-$locale');

        for (final step in [AddStadiumStep2Features, AddStadiumStep3Images]) {
          final next = find.text(ar ? 'متابعة' : 'Continue').last;
          await tester.ensureVisible(next);
          await tester.tap(next);
          await tester.pumpAndSettle();
          expect(find.byType(step), findsOneWidget);
        }
        final navigation = tester.state<NavigatorState>(find.byType(Navigator));
        navigation.pop();
        await tester.pumpAndSettle();
        expect(find.byType(OwnerAccountManagementScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
