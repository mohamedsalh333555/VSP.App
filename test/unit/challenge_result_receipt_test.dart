import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/repositories/booking/challenge_result_receipt.dart';
import 'package:vsp_application/data/models.dart';

void main() {
  ChallengeResultReceipt? receipt(Object? response) =>
      ChallengeResultReceipt.parse(
        bookingId: 'booking',
        teamId: 'my-team',
        outcome: MatchOutcome.draw,
        response: response,
      );

  test('partial and conflicting acknowledgments do not confirm the match', () {
    final waiting = receipt({
      'success': true,
      'state': 'waitingOpponent',
      'finalized': false,
      'submitted_by_team_id': 'my-team',
      'pending_outcome': 'draw',
    });
    final mismatch = receipt({
      'success': true,
      'state': 'mismatch',
      'finalized': false,
      'latest_submitted_by_team_id': 'my-team',
      'latest_outcome': 'draw',
    });
    expect(waiting?.state, ChallengeResultState.awaitingOpponent);
    expect(mismatch?.state, ChallengeResultState.mismatch);
    expect(waiting?.bookingId, 'booking');
    expect(mismatch?.teamId, 'my-team');
  });

  test('uses only a complete matching server confirmation', () {
    final confirmed = {
      'success': true,
      'state': 'confirmed',
      'finalized': true,
      'final_outcome': 'draw',
    };
    expect(receipt(confirmed)?.state, ChallengeResultState.confirmed);
    expect(receipt({...confirmed, 'finalized': false}), isNull);
    expect(receipt({...confirmed, 'final_outcome': 'homeWin'}), isNull);
    expect(receipt({...confirmed, 'success': false}), isNull);
    expect(receipt({'success': true}), isNull);
    expect(receipt(null), isNull);
  });

  test('never accepts a different captain’s pending result as this one', () {
    expect(
      receipt({
        'success': true,
        'state': 'waitingOpponent',
        'finalized': false,
        'submitted_by_team_id': 'other-team',
        'pending_outcome': 'draw',
      }),
      isNull,
    );
  });
}
