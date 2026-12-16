import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_calculator.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_models.dart';

void main() {
  group('BookingSlotCalculator Unit Tests', () {
    final testStadium = Stadium(
      id: 'std_123',
      name: 'Bernabeu Arena',
      location: 'Nasr City, Cairo',
      ownerId: 'own_1',
      imageUrl: 'https://example.com/stadium.jpg',
      type: 'Football',
      size: '5 VS 5',
      baths: 1,
      cafeteria: 1,
      playersPerTeam: 5,
      totalFieldCapacity: 10,
      pricePerHour: 400.0,
      basePrice: 400.0,
      area: '800 m²',
      openingTime: '04:00 PM',
      closingTime: '11:00 PM',
      features: {
        'workingHours': {
          'start': '16:00',
          'end': '23:00',
        },
      },
    );

    test('fresh preflight finds a conflict in the second half-hour and keeps the same duration', () {
      final day = DateTime(2027, 2, 12);
      final schedule = BookingSlotCalculator.generateDynamicTimeSlots(
        stadium: testStadium,
        isArabic: false,
      );
      final conflictStart = DateTime(2027, 2, 12, 16, 30);
      final concurrentBooking = Booking.fromDraft(
        id: 'fixture-concurrent-booking',
        draft: BookingDraft(
          stadiumId: testStadium.id,
          stadiumName: testStadium.name,
          ownerId: testStadium.ownerId,
          startTime: conflictStart,
          endTime: conflictStart.add(const Duration(minutes: 30)),
          bookingType: BookingType.personal,
          totalPrice: 200,
          isPrivate: true,
          rentBall: false,
        ),
        userId: 'fixture-other-user',
        status: BookingStatus.confirmed,
      );

      final result = BookingSlotCalculator.reviewSelection(
        selected: [schedule[0].key, schedule[1].key],
        schedule: schedule,
        stadium: testStadium,
        selectedDate: day,
        now: day,
        existingBookings: [concurrentBooking],
      );
      expect(result.valid, isTrue);
      expect(result.conflict, conflictStart);
      expect(result.laterStart, DateTime(2027, 2, 12, 17));

      final gap = BookingSlotCalculator.reviewSelection(
        selected: [schedule[0].key, schedule[2].key],
        schedule: schedule,
        stadium: testStadium,
        selectedDate: day,
        now: day,
        existingBookings: const [],
      );
      expect(gap.valid, isFalse);
    });

    test('free-hour pairs use the requested exact start and reject occupied halves or gaps', () {
      final day = DateTime(2027, 2, 12);
      final schedule = BookingSlotCalculator.generateDynamicTimeSlots(
        stadium: testStadium, isArabic: false,
      );
      final start = schedule.first.key;
      List<String> freeHour({
        List<Booking> occupied = const [],
        List<TimeSlotItem>? available,
        DateTime? now,
      }) => BookingSlotCalculator.availableFreeHour(
        startKey: start, schedule: available ?? schedule, stadium: testStadium,
        selectedDate: day, existingBookings: occupied, now: now ?? day,
      );

      expect(freeHour(), [start, schedule[1].key]);
      expect(freeHour(available: [schedule[0], ...schedule.skip(2)]), isEmpty);
      expect(freeHour(now: DateTime(2027, 2, 12, 16, 1)), isEmpty);
      for (final hour in [DateTime(2027, 2, 12, 16), DateTime(2027, 2, 12, 16, 30)]) {
        final occupied = Booking.fromDraft(
          id: 'fixture-booked', userId: 'fixture-user',
          status: BookingStatus.confirmed,
          draft: BookingDraft(
            stadiumId: testStadium.id, stadiumName: testStadium.name,
            ownerId: testStadium.ownerId, startTime: hour,
            endTime: hour.add(const Duration(minutes: 30)),
            bookingType: BookingType.personal, totalPrice: 200,
            isPrivate: true, rentBall: false,
          ),
        );
        expect(freeHour(occupied: [occupied]), isEmpty, reason: 'Conflict at $hour, fixture ${occupied.startTime} to ${occupied.endTime}');
      }
    });

    test('free-hour pair crosses midnight without moving to a different shift', () {
      final stadium = Stadium(
        id: 'fixture-overnight', name: 'Overnight', location: 'Aswan',
        ownerId: 'fixture-owner', imageUrl: '', type: 'Football', size: '5 VS 5',
        baths: 0, cafeteria: 0, playersPerTeam: 5, totalFieldCapacity: 10, pricePerHour: 400,
        basePrice: 400, area: '', openingTime: '11:00 PM', closingTime: '01:00 AM',
      );
      final day = DateTime(2027, 2, 12);
      final schedule = BookingSlotCalculator.generateDynamicTimeSlots(
        stadium: stadium, isArabic: true,
      );
      final pair = BookingSlotCalculator.availableFreeHour(
        startKey: schedule[1].key, schedule: schedule, stadium: stadium,
        selectedDate: day, existingBookings: const [], now: day,
      );
      expect(pair, [schedule[1].key, schedule[2].key]);
      expect(BookingSlotCalculator.getSlotDateTime(
        slotKey: pair.last, stadium: stadium, selectedDate: day,
      ), DateTime(2027, 2, 13));
    });

    test('generateDynamicTimeSlots creates 30-min intervals correctly', () {
      final slots = BookingSlotCalculator.generateDynamicTimeSlots(
        stadium: testStadium,
        isArabic: false,
      );

      // 16:00 to 23:00 = 7 hours = 14 intervals of 30 minutes
      expect(slots.length, 14);
      expect(slots.first.startMinutes, 16 * 60);
      expect(slots.last.startMinutes, 22 * 60 + 30);
    });

    test('generateDynamicTimeSlots skips break time slots', () {
      final stadiumWithBreak = Stadium(
        id: 'std_break',
        name: 'Break Stadium',
        location: 'Cairo',
        ownerId: 'own_1',
        imageUrl: 'https://example.com/break.jpg',
        type: 'Football',
        size: '5 VS 5',
        baths: 1,
        cafeteria: 1,
        playersPerTeam: 5,
        totalFieldCapacity: 10,
        pricePerHour: 300.0,
        basePrice: 300.0,
        area: '600 m²',
        features: {
          'workingHours': {'start': '16:00', 'end': '20:00'}, // 4 hours = 8 slots
          'breakTime': {'start': '18:00', 'end': '19:00'}, // 1 hour = 2 slots skipped
        },
      );

      final slots = BookingSlotCalculator.generateDynamicTimeSlots(
        stadium: stadiumWithBreak,
        isArabic: false,
      );

      // 8 total slots - 2 break slots = 6 active slots
      expect(slots.length, 6);
      for (final slot in slots) {
        expect(slot.startMinutes < (18 * 60) || slot.startMinutes >= (19 * 60), isTrue);
      }
    });

    test('getSlotDateTime resolves correct hour and minute', () {
      final date = DateTime(2026, 9, 15);
      final dt = BookingSlotCalculator.getSlotDateTime(
        slotKey: '16:30:00',
        stadium: testStadium,
        selectedDate: date,
      );

      expect(dt.year, 2026);
      expect(dt.month, 9);
      expect(dt.day, 15);
      expect(dt.hour, 16);
      expect(dt.minute, 30);
    });

    test('calculateNewSelectedSlots handles single selection and toggle-off', () {
      final date = DateTime(2026, 9, 15);
      final slots = <TimeSlotItem>[
        TimeSlotItem(startTime: '04:00 PM', endTime: '04:30 PM', key: '16:00:00', startMinutes: 960),
        TimeSlotItem(startTime: '04:30 PM', endTime: '05:00 PM', key: '16:30:00', startMinutes: 990),
      ];

      // 1. Initial selection
      final s1 = BookingSlotCalculator.calculateNewSelectedSlots(
        slotKey: '16:00:00',
        currentSelectedSlots: [],
        timeSlots: slots,
        stadium: testStadium,
        selectedDate: date,
        existingBookings: [],
      );
      expect(s1, ['16:00:00']);

      // 2. Toggle off
      final s2 = BookingSlotCalculator.calculateNewSelectedSlots(
        slotKey: '16:00:00',
        currentSelectedSlots: s1,
        timeSlots: slots,
        stadium: testStadium,
        selectedDate: date,
        existingBookings: [],
      );
      expect(s2, isEmpty);
    });

    test('calculateNewSelectedSlots builds contiguous range for 2-point selection', () {
      final date = DateTime.now().add(const Duration(days: 7));
      final slots = <TimeSlotItem>[
        TimeSlotItem(startTime: '04:00 PM', endTime: '04:30 PM', key: '16:00:00', startMinutes: 960),
        TimeSlotItem(startTime: '04:30 PM', endTime: '05:00 PM', key: '16:30:00', startMinutes: 990),
        TimeSlotItem(startTime: '05:00 PM', endTime: '05:30 PM', key: '17:00:00', startMinutes: 1020),
      ];

      final range = BookingSlotCalculator.calculateNewSelectedSlots(
        slotKey: '17:00:00',
        currentSelectedSlots: ['16:00:00'],
        timeSlots: slots,
        stadium: testStadium,
        selectedDate: date,
        existingBookings: [],
      );

      // Should automatically include the intermediate slot 16:30:00
      expect(range, ['16:00:00', '16:30:00', '17:00:00']);
    });
  });
}
