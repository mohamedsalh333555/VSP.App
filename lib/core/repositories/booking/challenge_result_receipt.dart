import '../../../data/models.dart';

enum ChallengeResultState { awaitingOpponent, mismatch, confirmed }

/// Server acknowledgment for one submission, not just a successful HTTP request.
class ChallengeResultReceipt {
  const ChallengeResultReceipt(
    this.bookingId,
    this.teamId,
    this.state, {
    this.summary,
  });

  final String bookingId;
  final String teamId;
  final ChallengeResultState state;
  final Map<String, dynamic>? summary;

  static ChallengeResultReceipt? parse({
    required String bookingId,
    required String teamId,
    required MatchOutcome outcome,
    required Object? response,
  }) {
    if (response is! Map || response['success'] != true) return null;
    final state = switch ((
      response['state'],
      response['finalized'],
      response['submitted_by_team_id'],
      response['pending_outcome'],
      response['latest_submitted_by_team_id'],
      response['latest_outcome'],
      response['final_outcome'],
    )) {
      ('waitingOpponent', false, final actor, final pending, _, _, _)
          when actor == teamId && pending == outcome.name =>
        ChallengeResultState.awaitingOpponent,
      ('mismatch', false, _, _, final actor, final pending, _)
          when actor == teamId && pending == outcome.name =>
        ChallengeResultState.mismatch,
      ('confirmed', true, _, _, _, _, final result)
          when result == outcome.name =>
        ChallengeResultState.confirmed,
      _ => null,
    };
    if (state == null) return null;
    final rawSummary = response['gamification_summary'];
    final summary =
        state == ChallengeResultState.confirmed &&
            rawSummary is Map &&
            rawSummary.keys.every((key) => key is String)
        ? Map<String, dynamic>.unmodifiable(rawSummary)
        : null;
    return ChallengeResultReceipt(bookingId, teamId, state, summary: summary);
  }
}
