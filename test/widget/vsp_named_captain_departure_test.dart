import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/team_repository.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/widgets/my_team/team_dialogs.dart';

class _Actor extends ChangeNotifier implements AuthProvider {
  @override
  User get currentUser => const User(
    id: 'captain',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2027-01-01',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TeamSource extends TeamRepository {
  final team = Team(
    id: 'fixture',
    name: 'Demo team',
    captainId: 'captain',
    captainName: 'Captain',
    captainImageUrl: '',
    date: '',
    stadium: '',
    pricePerPerson: 0,
    currentPlayers: 2,
    maxPlayers: 12,
    memberUids: const ['captain', 'successor'],
  );
  final confirmed = <String>[];

  @override
  Future<List<Team>> getUserTeams(String userId) async => [team];

  @override
  Future<({String id, String name})> previewCaptainDeparture(
    String teamId,
  ) async => (id: 'successor', name: 'Next Captain');

  @override
  Future<void> confirmCaptainDeparture(
    String teamId,
    String successorId,
  ) async {
    confirmed.add('$teamId/$successorId');
  }

  @override
  Future<void> removeMemberFromTeam(
    String teamId,
    String userId,
    String imageUrl,
  ) async {
    throw StateError('The unscoped route cannot confirm a captain transfer.');
  }
}

void main() {
  testWidgets(
    'preview names the successor and writes only after explicit confirmation',
    (tester) async {
      final actor = _Actor();
      final source = _TeamSource();
      addTearDown(actor.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: actor),
            Provider<TeamRepository>.value(value: source),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (routeContext) => Scaffold(
                        body: TextButton(
                          onPressed: () => TeamDialogs.showLeaveConfirmation(
                            routeContext,
                            team: source.team,
                            userId: 'captain',
                            isCaptain: true,
                            onSavingStarted: () {},
                            onSavingFinished: () {},
                          ),
                          child: const Text('Review departure'),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('My team'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('My team'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review departure'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Next Captain'), findsOneWidget);
      expect(source.confirmed, isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(source.confirmed, isEmpty);
      await tester.tap(find.text('Review departure'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Leave'));
      await tester.pumpAndSettle();
      expect(source.confirmed, ['fixture/successor']);
    },
  );
}
