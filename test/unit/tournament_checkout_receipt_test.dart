import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/repositories/tournament/tournament_checkout_receipt.dart';

void main() {
  TournamentCheckoutReceipt checkout({
    String? registration,
    String? payment,
    List<Map<String, dynamic>> orders = const [],
  }) => TournamentCheckoutReceipt.resolve(
    registrationStatus: registration,
    registrationPayment: payment,
    orders: orders,
  );

  Map<String, dynamic> order(String status) => {
    'payment_status': status,
    'order_reference': 'order-fixture',
  };

  test('existing unresolved order never starts a second order', () {
    expect(checkout().canStartPayment, isTrue);
    expect(checkout(orders: [order('pending')]).canStartPayment, isFalse);
    expect(
      checkout(registration: 'pending').canStartPayment,
      isFalse,
      reason: 'another captain may own the current order',
    );
    expect(checkout(orders: [order('paid')]).canStartPayment, isFalse);
  });

  test('paid order without confirmed registration is not a confirmed seat', () {
    final paid = checkout(
      registration: 'pending',
      payment: 'pending',
      orders: [order('pending'), order('paid')],
    );
    expect(paid.state, TournamentCheckoutState.paidAwaitingRegistration);
    expect(paid.orderReference, 'order-fixture');
    expect(
      checkout(registration: 'confirmed', payment: 'pending').state,
      isNot(TournamentCheckoutState.registered),
    );
    expect(
      checkout(registration: 'confirmed', payment: 'paid').state,
      TournamentCheckoutState.registered,
    );
  });

  test(
    'lost seat, refund process, and malformed response are not a new payment',
    () {
      final noSeat = checkout(orders: [order('failed_over_capacity')]);
      expect(noSeat.state, TournamentCheckoutState.noSeat);
      expect(noSeat.canStartPayment, isFalse);
      expect(
        checkout(payment: 'refund_pending').state,
        TournamentCheckoutState.refundPending,
      );
      expect(
        checkout(payment: 'refund_failed_manual_review').state,
        TournamentCheckoutState.refundNeedsReview,
      );
      expect(
        checkout(
          orders: [
            {'payment_status': 'paid'},
          ],
        ).state,
        TournamentCheckoutState.unavailable,
      );
    },
  );
}
