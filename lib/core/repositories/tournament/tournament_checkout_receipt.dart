enum TournamentCheckoutState {
  noOrder,
  awaitingPayment,
  paidAwaitingRegistration,
  registered,
  noSeat,
  refundPending,
  refunded,
  refundNeedsReview,
  unavailable,
}

/// Separate a payment provider receipt from a confirmed tournament place.
class TournamentCheckoutReceipt {
  const TournamentCheckoutReceipt(this.state, {this.orderReference});

  final TournamentCheckoutState state;
  final String? orderReference;

  bool get canStartPayment => state == TournamentCheckoutState.noOrder;

  static TournamentCheckoutReceipt resolve({
    required String? registrationStatus,
    required String? registrationPayment,
    required Iterable<Map<String, dynamic>> orders,
  }) {
    final unresolved = <String, Map<String, dynamic>>{};
    for (final order in orders) {
      final status = order['payment_status'];
      final ref = order['order_reference'];
      if (status is! String || ref is! String || ref.trim().isEmpty) {
        return const TournamentCheckoutReceipt(
          TournamentCheckoutState.unavailable,
        );
      }
      unresolved.putIfAbsent(status, () => order);
    }
    TournamentCheckoutReceipt from(String key, TournamentCheckoutState state) =>
        TournamentCheckoutReceipt(
          state,
          orderReference: unresolved[key]?['order_reference'] as String?,
        );

    if (registrationStatus == 'confirmed' && registrationPayment == 'paid') {
      return from('paid', TournamentCheckoutState.registered);
    }
    if (unresolved.containsKey('refund_failed_manual_review') ||
        registrationPayment == 'refund_failed_manual_review') {
      return from(
        'refund_failed_manual_review',
        TournamentCheckoutState.refundNeedsReview,
      );
    }
    if (unresolved.containsKey('refund_pending') ||
        registrationPayment == 'refund_pending') {
      return from('refund_pending', TournamentCheckoutState.refundPending);
    }
    if (unresolved.containsKey('failed_over_capacity')) {
      return from('failed_over_capacity', TournamentCheckoutState.noSeat);
    }
    if (unresolved.containsKey('paid') || registrationPayment == 'paid') {
      return from('paid', TournamentCheckoutState.paidAwaitingRegistration);
    }
    if (unresolved.containsKey('pending') || registrationStatus == 'pending') {
      return from('pending', TournamentCheckoutState.awaitingPayment);
    }
    if (registrationPayment == 'refunded') {
      return const TournamentCheckoutReceipt(TournamentCheckoutState.refunded);
    }
    if (registrationStatus != null || unresolved.isNotEmpty) {
      return const TournamentCheckoutReceipt(
        TournamentCheckoutState.unavailable,
      );
    }
    return const TournamentCheckoutReceipt(TournamentCheckoutState.noOrder);
  }
}
