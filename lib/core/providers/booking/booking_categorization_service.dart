import '../../../data/models.dart';

/// Categorized user bookings separated into upcoming, pending, and historical buckets.
class CategorizedUserBookings {
  final List<Booking> upcoming;
  final List<Booking> pending;
  final List<Booking> history;

  const CategorizedUserBookings({
    required this.upcoming,
    required this.pending,
    required this.history,
  });
}

/// Categorized owner bookings separated into upcoming and historical buckets.
class CategorizedOwnerBookings {
  final List<Booking> upcoming;
  final List<Booking> history;

  const CategorizedOwnerBookings({
    required this.upcoming,
    required this.history,
  });
}

/// Pure domain helper service for filtering, categorizing, and merging booking lists.
class BookingCategorizationService {
  const BookingCategorizationService._();

  /// Categorizes player bookings into upcoming, pending (recent grace period), and history.
  static CategorizedUserBookings categorizeUserBookings({
    required List<Booking> bookings,
    required DateTime now,
  }) {
    final upcoming = bookings
        .where((b) =>
            b.status == BookingStatus.confirmed &&
            b.endTime.isAfter(now))
        .toList();

    final tenMinutesAgo = now.subtract(const Duration(minutes: 10));
    final pending = bookings.where((b) {
      final isFuture = b.endTime.isAfter(now);
      final hasConfirmedSameSlot = upcoming.any(
        (u) =>
            u.status == BookingStatus.confirmed &&
            u.stadiumId == b.stadiumId &&
            u.startTime == b.startTime,
      );
      if (hasConfirmedSameSlot || !isFuture) return false;
      if (b.status != BookingStatus.pending) return false;
      // Keep recent rows for reconciliation while cleanup is pending.
      // This 10-minute UI retention is not permission to resume payment.
      final isRecent = b.createdAt.isAfter(tenMinutesAgo);
      final hasLiveServerHold = b.lockedUntil?.isAfter(now) ?? false;
      return !b.isPaid && (isRecent || hasLiveServerHold);
    }).toList();

    final history = bookings.where((b) {
      if (b.status == BookingStatus.completed || b.status == BookingStatus.noShow) return true;
      if (b.status == BookingStatus.confirmed && b.endTime.isBefore(now)) return true;
      if (b.status == BookingStatus.pending && b.endTime.isBefore(now)) return true;
      if (b.status == BookingStatus.cancelled) {
        // Exclude abandoned checkouts where no money was ever paid
        final bool isAbandonedCheckout =
            b.cancellationReason == 'Cancelled by user during payment checkout' ||
            (b.cancellationReason?.toLowerCase().contains('checkout') ?? false);
        final bool hasPaidMoney = b.depositPaid > 0 ||
            b.isDepositPaid ||
            b.isPaid ||
            b.paymentStatus == 'paid' ||
            b.paymentStatus == 'refunded' ||
            b.paymentStatus == 'refund_pending';
        if (isAbandonedCheckout && !hasPaidMoney) {
          return false; // Do not show fake abandoned drafts in player history
        }
        return true;
      }
      return false;
    }).toList();

    return CategorizedUserBookings(
      upcoming: upcoming,
      pending: pending,
      history: history,
    );
  }

  /// Categorizes owner bookings into upcoming and historical lists.
  static CategorizedOwnerBookings categorizeOwnerBookings({
    required List<Booking> bookings,
    required DateTime now,
  }) {
    final upcoming = bookings
        .where((b) => b.status == BookingStatus.confirmed && b.endTime.isAfter(now))
        .toList();

    final history = bookings
        .where((b) =>
            b.status == BookingStatus.completed ||
            b.status == BookingStatus.cancelled ||
            b.endTime.isBefore(now))
        .toList();

    return CategorizedOwnerBookings(
      upcoming: upcoming,
      history: history,
    );
  }

  /// Preserves locally created manual bookings unless cancelled or deleted.
  static List<Booking> mergeLocalManualBookings({
    required List<Booking> incomingBookings,
    required List<Booking> currentBookings,
    required Set<String> cancellingIds,
  }) {
    final result = List<Booking>.from(incomingBookings);
    final manualBookings = currentBookings.where((b) =>
        b.paymentTransactionId?.startsWith('MANUAL') == true &&
        b.status != BookingStatus.cancelled &&
        !cancellingIds.contains(b.id)).toList();

    for (final mb in manualBookings) {
      if (!result.any((b) =>
          b.id == mb.id ||
          (b.startTime.isAtSameMomentAs(mb.startTime) && b.stadiumId == mb.stadiumId))) {
        result.add(mb);
      }
    }
    return result;
  }

  /// Formats and localizes error message for public match actions.
  static String formatPublicMatchError(dynamic error) {
    final errorStr = error.toString();
    if (errorStr.contains('time_conflict')) {
      return 'time_conflict';
    } else if (errorStr.contains('match_is_full')) {
      return 'match_is_full';
    } else if (errorStr.contains('already_joined')) {
      return 'already_joined';
    } else {
      return errorStr.replaceAll('Exception: ', '');
    }
  }
}
