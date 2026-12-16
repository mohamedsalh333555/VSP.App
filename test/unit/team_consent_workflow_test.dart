import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/repositories/team/team_consent_workflow.dart';
import 'package:vsp_application/data/models.dart';

void main() {
  test(
    'creates a captain team once and tracks only acknowledged invitations',
    () async {
      var creations = 0;
      final calls = <String>[];
      final result = await TeamConsentWorkflow.create(
        captainId: 'captain',
        requestedPlayers: [
          'captain',
          '',
          'guest_draft',
          'one',
          'one',
          'two',
          'three',
        ],
        sameAccount: () => true,
        createCaptainTeam: () async {
          creations++;
          return 'confirmed-team';
        },
        invite: (team, player) async {
          expect(team, 'confirmed-team');
          calls.add(player);
          if (player == 'two') throw StateError('offline');
        },
      );
      expect(creations, 1);
      expect(result.teamId, 'confirmed-team');
      expect(calls, ['one', 'two', 'three']);
      expect(result.pendingInvitations, 2);
      expect(result.unsentInvitations, 1);
    },
  );

  test(
    'no roster operation is started if session changed or cap exceeded',
    () async {
      Future<TeamFormationResult> attempt(bool same, List<String> users) =>
          TeamConsentWorkflow.create(
            captainId: 'captain',
            requestedPlayers: users,
            sameAccount: () => same,
            createCaptainTeam: () async =>
                throw TestFailure('unexpected creation'),
            invite: (_, _) async => throw TestFailure('unexpected invite'),
          );
      await expectLater(attempt(false, []), throwsStateError);
      await expectLater(
        attempt(
          true,
          List.generate(Team.membershipCapacity, (i) => 'player-$i'),
        ),
        throwsStateError,
      );
    },
  );

  test(
    'a session change after captain creation does not send selected invitations',
    () async {
      var same = true;
      final result = await TeamConsentWorkflow.create(
        captainId: 'captain',
        requestedPlayers: ['uninvited'],
        sameAccount: () => same,
        createCaptainTeam: () async {
          same = false;
          return 'confirmed-team';
        },
        invite: (_, _) async =>
            throw TestFailure('must not send from another session'),
      );
      expect(result.pendingInvitations, 0);
      expect(result.unsentInvitations, 1);
    },
  );
}
