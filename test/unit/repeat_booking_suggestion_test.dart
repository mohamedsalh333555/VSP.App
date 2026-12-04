import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_calculator.dart';
import 'package:vsp_application/features/player/widgets/booking/repeat_booking_suggestion.dart';

Booking fixture(DateTime start, {
  String id = 'past',
  BookingStatus status = BookingStatus.completed,
  BookingType type = BookingType.personal,
  DateTime? operationalDate,
}) => Booking(
  id: id, stadiumId: 'pitch', stadiumName: 'Pitch', ownerId: 'owner',
  startTime: start, endTime: start.add(const Duration(hours: 1)),
  operationalDate: operationalDate, bookingType: type, isPrivate: true,
  rentBall: false, totalPrice: 160, paymentMethod: 'paymob', status: status,
  createdByUserId: 'player', createdAt: start,
);

void main() {
  final stadium = Stadium(
    id: 'pitch', name: 'Pitch', location: 'Aswan', imageUrl: '',
    type: 'Football', size: '5-a-side', baths: 1, cafeteria: 0,
    playersPerTeam: 5, totalFieldCapacity: 10, pricePerHour: 160.0,
    area: 'Aswan', openingTime: '04:00 PM', closingTime: '03:00 AM',
  );
  final timeSlots = BookingSlotCalculator.generateDynamicTimeSlots(
    stadium: stadium, isArabic: false,
  );

  test('offers the same wall clock time next week to the booking creator', () {
    final past = fixture(DateTime(2027, 1, 3, 20));
    final suggestion = RepeatBookingSuggestion.fromBooking(
      past, viewerId: 'player', now: DateTime(2027, 1, 5),
    )!;
    expect(suggestion.date, DateTime(2027, 1, 10));
    expect(suggestion.start, DateTime(2027, 1, 10, 20));
    expect(suggestion.slots, 2);
    expect(suggestion.choices(
      stadium: stadium, timeSlots: timeSlots, existingBookings: [],
      now: DateTime(2027, 1, 5),
    ).first.map((s) => s.key), ['20:00:00', '20:30:00']);
  });

  test('the overnight period stays on the previous operational date', () {
    final past = fixture(
      DateTime(2027, 1, 4, 1),
      operationalDate: DateTime(2027, 1, 3),
    );
    final suggestion = RepeatBookingSuggestion.fromBooking(
      past, viewerId: 'player', now: DateTime(2027, 1, 6),
    )!;
    expect(suggestion.date, DateTime(2027, 1, 10));
    expect(suggestion.start, DateTime(2027, 1, 11, 1));
    expect(suggestion.choices(
      stadium: stadium, timeSlots: timeSlots, existingBookings: [],
      now: DateTime(2027, 1, 6),
    ).first.map((s) => s.key), ['01:00:00', '01:30:00']);
  });

  test('an occupied second half-hour removes the exact choice', () {
    final past = fixture(DateTime(2027, 1, 3, 20));
    final suggestion = RepeatBookingSuggestion.fromBooking(
      past, viewerId: 'player', now: DateTime(2027, 1, 5),
    )!;
    final options = suggestion.choices(
      stadium: stadium, timeSlots: timeSlots,
      existingBookings: [fixture(DateTime(2027, 1, 10, 20, 30), id: 'busy')],
      now: DateTime(2027, 1, 5),
    );
    expect(options.length, 2);
    expect(options.first.map((s) => s.key), ['19:30:00', '20:00:00']);
    expect(options.expand((group) => group.map((s) => s.key)), isNot(contains('20:30:00')));
  });

  test('does not repeat cancelled bookings, no-shows, challenges, or old dates', () {
    final start = DateTime(2027, 1, 3, 20);
    final now = DateTime(2027, 1, 5);
    for (final booking in [
      fixture(start, status: BookingStatus.cancelled),
      fixture(start, status: BookingStatus.noShow),
      fixture(start, type: BookingType.challenge),
      fixture(start, type: BookingType.openJoin),
      fixture(DateTime(2026, 12, 2, 20)),
    ]) {
      expect(RepeatBookingSuggestion.fromBooking(
        booking, viewerId: 'player', now: now,
      ), isNull);
    }
    expect(RepeatBookingSuggestion.fromBooking(
      fixture(start), viewerId: 'some-one-else', now: now,
    ), isNull);
  });
}
