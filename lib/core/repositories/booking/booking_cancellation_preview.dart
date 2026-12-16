enum CancellationEligibility {
  eligible,
  outsideWindow,
  cancelled,
  completed,
  ownerManaged,
  unavailable,
}

enum CancellationRefundKind { none, cashAtVenue, gatewayPrincipal, review }

class BookingCancellationPreview {
  final CancellationEligibility eligibility;
  final CancellationRefundKind? refundKind;
  final DateTime? cairoDeadline;
  final int? confirmedPaidMinor;
  final int? notRefundedMinor;
  final int? estimatedRefundMinor;

  const BookingCancellationPreview(
    this.eligibility, {
    this.refundKind,
    this.cairoDeadline,
    this.confirmedPaidMinor,
    this.notRefundedMinor,
    this.estimatedRefundMinor,
  });

  static const unavailable = BookingCancellationPreview(
    CancellationEligibility.unavailable,
  );

  factory BookingCancellationPreview.fromPayload(Object? data) {
    if (data is! Map) return unavailable;
    final eligibility = switch (data['state']) {
      'eligible' => CancellationEligibility.eligible,
      'outside_window' => CancellationEligibility.outsideWindow,
      'cancelled' => CancellationEligibility.cancelled,
      'completed' => CancellationEligibility.completed,
      'owner_managed' => CancellationEligibility.ownerManaged,
      _ => CancellationEligibility.unavailable,
    };
    if (eligibility != CancellationEligibility.eligible) {
      return BookingCancellationPreview(eligibility);
    }
    final kind = switch (data['refund_kind']) {
      'none' => CancellationRefundKind.none,
      'cash_at_venue' => CancellationRefundKind.cashAtVenue,
      'gateway_principal' => CancellationRefundKind.gatewayPrincipal,
      _ => CancellationRefundKind.review,
    };
    int? minorFrom(Object? raw) =>
        raw is num &&
            raw.isFinite &&
            raw >= 0 &&
            raw <= 9007199254740991 &&
            raw == raw.truncateToDouble()
        ? raw.toInt()
        : null;
    final rawClock = data['deadline_cairo'];
    final cairo =
        rawClock is String &&
            RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}$').hasMatch(rawClock)
        ? DateTime.tryParse('${rawClock}Z')
        : null;
    return BookingCancellationPreview(
      eligibility,
      refundKind: kind,
      cairoDeadline: cairo,
      estimatedRefundMinor: minorFrom(data['estimated_refund_minor']),
      confirmedPaidMinor: minorFrom(data['confirmed_paid_minor']),
      notRefundedMinor: minorFrom(data['not_refunded_minor']),
    );
  }
}

abstract interface class BookingCancellationPreviewSource {
  Future<BookingCancellationPreview> previewPlayerCancellation(
    String bookingId,
  );
}
