import '../../../../data/models.dart';

/// Identifies the one urgent player response from current booking records.
abstract final class BookingResponsePriority {
  static Booking? nextReschedule(
    Iterable<Booking> upcoming, {
    required String? userId,
    required DateTime now,
  }) {
    if (userId == null || userId.isEmpty) return null;
    Booking? next;
    for (final booking in upcoming) {
      final proposedStart = booking.proposedStartTime;
      final proposedEnd = booking.proposedEndTime;
      if (booking.id.isEmpty ||
          booking.createdByUserId != userId ||
          (booking.status != BookingStatus.confirmed &&
              booking.status != BookingStatus.upcoming) ||
          booking.rescheduleStatus != 'pending' ||
          !booking.startTime.isAfter(now) ||
          proposedStart == null ||
          proposedEnd == null ||
          !proposedStart.isAfter(now) ||
          !proposedEnd.isAfter(proposedStart)) {
        continue;
      }
      if (next == null ||
          booking.startTime.isBefore(next.startTime) ||
          (booking.startTime.isAtSameMomentAs(next.startTime) &&
              booking.id.compareTo(next.id) < 0)) {
        next = booking;
      }
    }
    return next;
  }
}
