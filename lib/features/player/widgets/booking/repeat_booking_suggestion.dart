import '../../../../core/utils/app_date_formatter.dart';
import '../../../../data/models.dart';
import 'booking_slot_calculator.dart';
import 'booking_slot_models.dart';

class RepeatBookingSuggestion {
  final DateTime date;
  final DateTime start;
  final int slots;

  const RepeatBookingSuggestion({
    required this.date,
    required this.start,
    required this.slots,
  });

  static RepeatBookingSuggestion? fromBooking(
    Booking booking, {
    required String? viewerId,
    required DateTime now,
  }) {
    if (viewerId == null ||
        viewerId.isEmpty ||
        viewerId != booking.createdByUserId ||
        booking.stadiumId.isEmpty ||
        booking.status != BookingStatus.completed ||
        booking.endTime.isAfter(now) ||
        (booking.bookingType != BookingType.personal &&
            booking.bookingType != BookingType.team)) {
      return null;
    }
    final seconds = booking.endTime.difference(booking.startTime).inSeconds;
    const slotSeconds = 30 * 60;
    if (seconds <= 0 || seconds % slotSeconds != 0) return null;
    final start = booking.startTime.toLocal();
    final op = booking.operationalDate ??
        AppDateFormatter.getOperationalDate(start);
    final nextStart = DateTime(
      start.year, start.month, start.day + 7, start.hour, start.minute,
    );
    if (!nextStart.isAfter(now)) return null;
    return RepeatBookingSuggestion(
      date: DateTime(op.year, op.month, op.day + 7),
      start: nextStart,
      slots: seconds ~/ slotSeconds,
    );
  }

  /// All slots in a choice must be contiguous, future, and currently available.
  /// Results are ordered by proximity; the exact match, if any, comes first.
  List<List<TimeSlotItem>> choices({
    required Stadium stadium,
    required List<TimeSlotItem> timeSlots,
    required List<Booking> existingBookings,
    required DateTime now,
  }) {
    if (slots <= 0 || slots > timeSlots.length) return const [];
    DateTime time(TimeSlotItem slot) => BookingSlotCalculator.getSlotDateTime(
      slotKey: slot.key, stadium: stadium, selectedDate: date,
    );
    final candidates = <List<TimeSlotItem>>[];
    for (var index = 0; index + slots <= timeSlots.length; index++) {
      final items = timeSlots.sublist(index, index + slots);
      final first = time(items.first);
      if (!first.isAfter(now)) continue;
      var available = true;
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        if (time(item).difference(first).inMinutes != i * 30 ||
            BookingSlotCalculator.isSlotBooked(
              slotKey: item.key,
              stadium: stadium,
              selectedDate: date,
              existingBookings: existingBookings,
            )) {
          available = false;
          break;
        }
      }
      if (available) candidates.add(items);
    }
    candidates.sort((a, b) {
      final aTime = time(a.first);
      final bTime = time(b.first);
      final byDistance = aTime.difference(start).abs().compareTo(
        bTime.difference(start).abs(),
      );
      return byDistance == 0 ? aTime.compareTo(bTime) : byDistance;
    });
    return candidates.take(2).toList(growable: false);
  }
}
