import '../../../data/models.dart';

class TeamFormationResult {
  const TeamFormationResult({
    required this.teamId,
    required this.pendingInvitations,
    required this.unsentInvitations,
  });

  final String teamId;
  final int pendingInvitations;
  final int unsentInvitations;
}

class TeamMembershipInvitation {
  const TeamMembershipInvitation({
    required this.id,
    required this.teamName,
    required this.expiresAt,
  });

  final String id;
  final String teamName;
  final DateTime expiresAt;
}

/// A successful captain-only creation is never retried as a new team merely
/// because an independent invitation was not acknowledged.
abstract final class TeamConsentWorkflow {
  static Future<TeamFormationResult> create({
    required String captainId,
    required Iterable<String> requestedPlayers,
    required bool Function() sameAccount,
    required Future<String> Function() createCaptainTeam,
    required Future<void> Function(String teamId, String playerId) invite,
  }) async {
    final players = requestedPlayers
        .map((id) => id.trim())
        .where(
          (id) => id.isNotEmpty && id != captainId && !id.startsWith('guest_'),
        )
        .toSet();
    if (captainId.isEmpty || !sameAccount()) {
      throw StateError('SESSION_CHANGED');
    }
    if (players.length >= Team.membershipCapacity) {
      throw StateError('TEAM_ROSTER_LIMIT');
    }
    final teamId = await createCaptainTeam();
    var pending = 0;
    for (final playerId in players) {
      if (!sameAccount()) break;
      try {
        await invite(teamId, playerId);
        pending++;
      } catch (_) {
        // Do not retry an unconfirmed send or roll back the created team.
      }
    }
    return TeamFormationResult(
      teamId: teamId,
      pendingInvitations: pending,
      unsentInvitations: players.length - pending,
    );
  }
}
