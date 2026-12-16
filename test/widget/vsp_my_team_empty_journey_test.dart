import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/team_repository.dart';
import 'package:vsp_application/core/repositories/team/team_consent_workflow.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/profile_subscreens/my_team_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _PlayerIdentity extends ChangeNotifier implements AuthProvider {
  @override
  final currentUser = const User(
    id: 'player-fixture',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2000-01-01',
  );

  @override
  final userModel = UserModel(
    uid: 'player-fixture',
    email: 'player@example.invalid',
    role: 'player',
    name: 'Fixture Player',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoTeamRepository extends TeamRepository {
  @override
  Future<List<TeamMembershipInvitation>> getPendingTeamInvitations(String userId) async => const [];

  @override
  Future<List<Team>> getUserTeams(String userId) async {
    expect(userId, 'player-fixture');
    return const [];
  }

  @override
  Stream<List<Map<String, dynamic>>> streamUserMembership(String userId) =>
      const Stream.empty();
}

void main() {
  setUpAll(loadJourneyFonts);

  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets('My Team first setup: $locale', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final player = _PlayerIdentity();
      addTearDown(player.dispose);
      final captureKey = GlobalKey();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: player),
            Provider<TeamRepository>(create: (_) => _NoTeamRepository()),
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
            home: const MyTeamScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final screen = find.byType(MyTeamScreen);
      final l10n = AppLocalizations.of(tester.element(screen))!;
      final name = find.byType(TextField);
      expect(name, findsOneWidget);
      final sport = find.byType(DropdownButton<String>);
      expect(sport, findsOneWidget);

      await captureJourney(tester, captureKey, 'my-team-empty-$locale');
      await tester.enterText(name, 'Fixture Five');
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(name).controller!.text, 'Fixture Five');
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      await tester.ensureVisible(sport);
      final dropdown = tester.widget<DropdownButton<String>>(sport);
      final option = dropdown.items!.single;
      expect(option.value, 'Football');
      final optionLabel = (option.child as Text).data!;
      await tester.tap(sport);
      await tester.pumpAndSettle();
      final menuLabel = find.text(optionLabel).hitTestable();
      expect(menuLabel, findsWidgets);
      await tester.tap(menuLabel.last);
      await tester.pumpAndSettle();
      expect(tester.widget<DropdownButton<String>>(sport).value, option.value);

      final create = find.text(l10n.createTeam);
      await tester.ensureVisible(create);
      await tester.pumpAndSettle();
      expect(create.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
