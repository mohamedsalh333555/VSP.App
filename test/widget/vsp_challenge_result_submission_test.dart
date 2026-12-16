import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/widgets/match_result_modal.dart';

void main() {
  testWidgets('away captain can submit a draw once while pending', (
    tester,
  ) async {
    final completion = Completer<void>();
    final outcomes = <MatchOutcome>[];
    final booking = Booking(
      id: 'result-fixture',
      ownerId: 'owner',
      stadiumId: 'pitch',
      stadiumName: 'Pitch',
      startTime: DateTime(2027, 1, 1, 10),
      endTime: DateTime(2027, 1, 1, 11),
      bookingType: BookingType.challenge,
      isPrivate: true,
      rentBall: false,
      createdByUserId: 'captain-home',
      totalPrice: 110,
      paymentMethod: "card",
      status: BookingStatus.completed,
      createdAt: DateTime(2027, 1, 1),
      playerTeamId: 'home',
      opponentTeamId: 'away',
      playerTeamName: 'Home',
      opponentTeamName: 'Away',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchResultModal(
            booking: booking,
            submittingTeamId: 'away',
            onConfirm: (outcome, rating, review) async {
              outcomes.add(outcome);
              await completion.future;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Draw'));
    await tester.pumpAndSettle();
    final submit = find.text('Submit Result');
    await tester.ensureVisible(submit);
    final point = tester.getCenter(submit);
    await tester.tapAt(point);
    await tester.tapAt(point);
    await tester.pump();
    expect(outcomes, [MatchOutcome.draw]);
    await tester.tapAt(point);
    await tester.pump();
    expect(outcomes, [MatchOutcome.draw]);
    completion.complete();
    await tester.pumpAndSettle();
    expect(find.text('Submit Result'), findsOneWidget);
  });
}
