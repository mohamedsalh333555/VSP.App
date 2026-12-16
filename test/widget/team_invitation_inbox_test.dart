import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/team/team_consent_workflow.dart';
import 'package:vsp_application/core/repositories/team_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/player/widgets/my_team/team_invitation_inbox.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _Account extends ChangeNotifier implements AuthProvider {
  @override
  final User? currentUser = const User(
    id: 'player',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2000-01-01',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InvitationFixture extends TeamRepository {
  final responses = <bool>[];
  @override
  Future<List<TeamMembershipInvitation>> getPendingTeamInvitations(
    String userId,
  ) async {
    expect(userId, 'player');
    return responses.isNotEmpty
        ? []
        : [
            TeamMembershipInvitation(
              id: 'fixture-invite',
              teamName: 'Aswan Test Club',
              expiresAt: DateTime.now().add(const Duration(days: 1)),
            ),
          ];
  }

  @override
  Future<void> answerTeamInvitation(String id, {required bool accept}) async {
    expect(id, 'fixture-invite');
    responses.add(accept);
  }
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final ar in [false, true]) {
    testWidgets('the player must explicitly answer an invitation: ar=$ar', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final auth = _Account();
      addTearDown(auth.dispose);
      final repository = _InvitationFixture();
      var accepted = 0;
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
            locale: Locale(ar ? 'ar' : 'en'),
            theme: AppTheme.darkTheme,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: Scaffold(
              body: TeamInvitationInbox(
                userId: 'player',
                repository: repository,
                onAccepted: () async {
                  accepted++;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Aswan Test Club'), findsOneWidget);
      expect(repository.responses, isEmpty);
      final button = find.text(ar ? 'قبول الدعوة' : 'Accept invitation');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(repository.responses, [true]);
      expect(accepted, 1);
      expect(find.text('Aswan Test Club'), findsNothing);
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    });
  }
}
