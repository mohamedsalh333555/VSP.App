import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../../../core/services/vsp_time_service.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../data/models.dart';

/// Calculation engine for pitch schedule slots, handling split shifts, overnight bookings,
/// operational day boundary calculation, and slot merging.
class OwnerScheduleSlotsBuilder {
  static int _minuteOfDay(String? raw) =>
      raw == null || raw.trim().isEmpty ? 16 * 60 : AppDateFormatter.parseTimeToMinutes(raw);

  static ({DateTime start, DateTime end}) shiftWindow(Stadium stadium, DateTime date) {
    final opening = _minuteOfDay(stadium.openingTime);
    final closing = _minuteOfDay(stadium.closingTime);
    final start = DateTime(date.year, date.month, date.day, opening ~/ 60, opening % 60);
    final end = DateTime(
      date.year, date.month, date.day + (closing <= opening ? 1 : 0),
      closing ~/ 60, closing % 60,
    );
    return (start: start, end: end);
  }

  static DateTime getOperationalBaseDate(Stadium? selectedStadium, BuildContext context) {
    final now = VSPTimeService.now.toLocal();
    if (selectedStadium == null) return AppDateFormatter.getOperationalDate(now);
    final today = DateTime(now.year, now.month, now.day);
    final previous = DateTime(now.year, now.month, now.day - 1);
    final window = shiftWindow(selectedStadium, previous);
    return now.isBefore(window.end) ? previous : today;
  }

  static List<Map<String, dynamic>> generateRawSlots({
    required Stadium selectedStadium,
    required DateTime selectedDate,
    required List<Booking> dayBookings,
    required BuildContext context,
  }) {
    List<Map<String, dynamic>> slots = [];
    try {
      final window = shiftWindow(selectedStadium, selectedDate);
      final breakStartMin = selectedStadium.isSplitShift
          ? AppDateFormatter.parseTimeToMinutes(selectedStadium.breakStartTime)
          : -1;
      final breakEndMin = selectedStadium.isSplitShift
          ? AppDateFormatter.parseTimeToMinutes(selectedStadium.breakEndTime)
          : -1;
      final isArSlot = Localizations.localeOf(context).languageCode == 'ar';
      final locale = isArSlot ? 'ar' : 'en';
      for (var slotTime = window.start; slotTime.isBefore(window.end);) {
        final proposedEnd = slotTime.add(const Duration(minutes: 30));
        final slotEnd = proposedEnd.isBefore(window.end) ? proposedEnd : window.end;
        final currentH = slotTime.hour;
        final currentM = slotTime.minute;
        final currentSlotMin = currentH * 60 + currentM;
        final endSlotMin = currentSlotMin + slotEnd.difference(slotTime).inMinutes;
        final timeStr = AppDateFormatter.formatHourMin(currentH, currentM, isArSlot);

        var isBreak = false;
        if (breakStartMin >= 0 && breakEndMin >= 0 && breakStartMin != breakEndMin) {
          final breakLength = (breakEndMin - breakStartMin + 1440) % 1440;
          for (final shift in [-1440, 0, 1440]) {
            final start = breakStartMin + shift;
            if (currentSlotMin < start + breakLength && start < endSlotMin) {
              isBreak = true;
              break;
            }
          }
        }
        final afterMidnight = slotTime.year != window.start.year ||
            slotTime.month != window.start.month || slotTime.day != window.start.day;
        final shiftDay = DateFormat('EEEE', locale).format(window.start);
        final actualDay = DateFormat('EEE, d MMM', locale).format(slotTime);
        final nightLabel = afterMidnight
            ? (isArSlot ? 'وردية $shiftDay · $actualDay' : '$shiftDay shift · $actualDay')
            : '';
        final booking = dayBookings.cast<Booking?>().firstWhere(
          (b) => b != null && b.startTime.isBefore(slotEnd) && slotTime.isBefore(b.endTime),
          orElse: () => null,
        );
        if (isBreak) {
          slots.add({
            'time': timeStr,
            'hour': currentH,
            'minute': currentM,
            'type': 'break',
            'slotTime': slotTime,
            'slotEndTime': slotEnd,
            'nightLabel': nightLabel,
          });
        } else if (booking == null) {
          slots.add({
            'time': timeStr,
            'hour': currentH,
            'minute': currentM,
            'type': 'empty',
            'slotTime': slotTime,
            'slotEndTime': slotEnd,
            'nightLabel': nightLabel,
          });
        } else {
          final bool isMaintenance = booking.bookingType == BookingType.maintenance;
          final bool isManual = booking.paymentTransactionId?.contains('MANUAL') ?? false;
          slots.add({
            'time': timeStr,
            'hour': currentH,
            'minute': currentM,
            'type': isMaintenance ? 'maintenance' : (isManual ? 'manual' : 'player'),
            'name': isMaintenance
                ? (isArSlot ? 'مغلق للصيانة' : 'Closed for maintenance')
                : ((booking.playerTeamName?.trim().isNotEmpty == true
                        ? booking.playerTeamName
                        : (booking.hostName?.trim().isNotEmpty == true ? booking.hostName : null)) ??
                    (isArSlot ? 'حجز يدوي' : 'Manual Booking')),
            'booking': booking,
            'isManaged': !isMaintenance,
            'slotTime': slotTime,
            'slotEndTime': slotEnd,
            'nightLabel': nightLabel,
          });
        }

        slotTime = slotEnd;
      }
    } catch (_) {
      slots.clear();
    }
    return slots;
  }

  static List<Map<String, dynamic>> mergeConsecutiveSlots(
    List<Map<String, dynamic>> slots,
    BuildContext context,
  ) {
    final List<Map<String, dynamic>> mergedSlots = [];
    int si = 0;
    while (si < slots.length) {
      final slot = slots[si];
      final booking = slot['booking'] as Booking?;
      if (booking == null) {
        if (slot['type'] == 'break') {
          int sj = si + 1;
          while (sj < slots.length && slots[sj]['type'] == 'break') {
            sj++;
          }
          if (sj > si + 1) {
            final lastSlot = slots[sj - 1];
            final endSlotTime = lastSlot['slotEndTime'] as DateTime?;
            final endHour = endSlotTime?.hour ?? 0;
            final endMin = endSlotTime?.minute ?? 0;
            final endH12 = endHour == 0 ? 12 : (endHour > 12 ? endHour - 12 : endHour);
            final isAr = Localizations.localeOf(context).languageCode == 'ar';
            final endPeriod = isAr ? (endHour >= 12 ? 'م' : 'ص') : (endHour >= 12 ? 'PM' : 'AM');
            final endTimeStr = '$endH12:${endMin.toString().padLeft(2, '0')} $endPeriod';

            mergedSlots.add({
              ...slot,
              'merged': true,
              'slotCount': sj - si,
              'endTimeStr': endTimeStr,
            });
            si = sj;
            continue;
          }
        }
        mergedSlots.add(slot);
        si++;
        continue;
      }

      // Find all consecutive slots with same booking id
      int sj = si + 1;
      while (sj < slots.length) {
        final next = slots[sj];
        final nextBooking = next['booking'] as Booking?;
        if (nextBooking != null && nextBooking.id == booking.id) {
          sj++;
        } else {
          break;
        }
      }
      final lastSlot = slots[sj - 1];
      final endDisplayTime = lastSlot['slotEndTime'] as DateTime?;
      final startDisplayTime = slot['slotTime'] as DateTime?;
      final durationMins = endDisplayTime != null && startDisplayTime != null
          ? endDisplayTime.difference(startDisplayTime).inMinutes
          : (sj - si) * 30;
      final endHour = endDisplayTime?.hour ?? 0;
      final endMin = endDisplayTime?.minute ?? 0;
      final endH12 = endHour == 0 ? 12 : (endHour > 12 ? endHour - 12 : endHour);
      final isAr = Localizations.localeOf(context).languageCode == 'ar';
      final endPeriod = isAr ? (endHour >= 12 ? 'م' : 'ص') : (endHour >= 12 ? 'PM' : 'AM');
      final endTimeStr = '$endH12:${endMin.toString().padLeft(2, '0')} $endPeriod';

      String durationLabel;
      if (isAr) {
        if (durationMins == 60) {
          durationLabel = 'ساعة';
        } else if (durationMins == 90) {
          durationLabel = 'ساعة ونصف';
        } else if (durationMins == 120) {
          durationLabel = 'ساعتين';
        } else if (durationMins % 60 == 0) {
          durationLabel = '${durationMins ~/ 60} ساعات';
        } else {
          durationLabel = '${durationMins ~/ 60}س ${durationMins % 60}د';
        }
      } else {
        if (durationMins == 60) {
          durationLabel = '1 hr';
        } else if (durationMins == 90) {
          durationLabel = '1.5 hr';
        } else if (durationMins % 60 == 0) {
          durationLabel = '${durationMins ~/ 60} hrs';
        } else {
          durationLabel = '${durationMins ~/ 60}h ${durationMins % 60}m';
        }
      }

      mergedSlots.add({
        ...slot,
        'merged': true,
        'slotCount': sj - si,
        'durationMins': durationMins,
        'durationLabel': durationLabel,
        'endTimeStr': endTimeStr,
      });
      si = sj;
    }

    return mergedSlots;
  }
}
