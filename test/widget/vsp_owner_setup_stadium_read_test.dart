import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/stadium_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/screens/facility_onboarding_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _Owner extends ChangeNotifier implements AuthProvider {
  @override
  User? currentUser = const User(
    id: 'fixture-owner',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2000-01-01',
  );

  void changeSession(User? user) {
    currentUser = user;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StadiumReads extends StadiumRepository {
  final requestedOwners = <String>[];

  @override
  Stream<List<Stadium>> watchOwnerStadiumsForSetup(String ownerId) async* {
    requestedOwners.add(ownerId);
    if (requestedOwners.length == 1) {
      throw StateError('fixture network failure');
    }
    yield const [];
  }
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final ar in [false, true]) {
    testWidgets('a failed load never offers duplicate first stadium: ar=$ar', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final account = _Owner();
      final reads = _StadiumReads();
      addTearDown(account.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: account),
            Provider<StadiumRepository>.value(value: reads),
          ],
          child: MaterialApp(
            locale: Locale(ar ? 'ar' : 'en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: AppTheme.darkTheme,
            home: const FacilityOnboardingScreen(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final add = find.text(ar ? 'إضافة ملعب' : 'Add stadium');
      expect(add, findsNothing);
      expect(
        find.text(ar ? 'تعذّر تحميل ملاعبك' : 'Could not load your stadiums'),
        findsOneWidget,
      );
      await tester.tap(find.text(ar ? 'حاول تاني' : 'Try again'));
      await tester.pumpAndSettle();
      expect(add, findsOneWidget);
      final identity = account.currentUser;
      account.changeSession(null);
      await tester.pumpAndSettle();
      expect(add, findsNothing);
      account.changeSession(identity);
      await tester.pumpAndSettle();
      expect(add, findsOneWidget);
      expect(reads.requestedOwners, [
        'fixture-owner',
        'fixture-owner',
        'fixture-owner',
      ]);
      expect(tester.takeException(), isNull);
    });
  }
}
