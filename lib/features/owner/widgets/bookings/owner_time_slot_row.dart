import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/services/vsp_time_service.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../data/models.dart';
import '../quick_phone_booking_modal.dart';
import 'owner_slot_card.dart';

/// Row widget rendering the time label alongside the dynamic OwnerSlotCard,
/// equipped with Quick Phone Booking tap & long-press shortcuts.
class OwnerTimeSlotRow extends StatelessWidget {
  final Map<String, dynamic> slot;
  final Stadium selectedStadium;
  final List<Map<String, dynamic>> allRawSlots;
  final int selectedDayIndex;
  final DateTime baseDate;
  final VoidCallback onQuickBookingDone;
  final QuickPhoneBookingDraft? initialDraft;
  final ValueChanged<QuickPhoneBookingDraft>? onChooseAnotherSlot;
  final void Function({required bool isEdit, required Map<String, dynamic> slot, required Stadium stadium})
      onShowBookingModal;

  const OwnerTimeSlotRow({
    super.key,
    required this.slot,
    required this.selectedStadium,
    required this.allRawSlots,
    required this.selectedDayIndex,
    required this.baseDate,
    required this.onQuickBookingDone,
    this.initialDraft,
    this.onChooseAnotherSlot,
    required this.onShowBookingModal,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMerged = slot['merged'] == true;

    final timeLabel = Text(
      slot['time'] as String,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: VSPColors.textSecondary,
        fontSize: VspTypeSize.label,
      ),
    );
    final endLabel = isMerged
        ? Text(
            slot['endTimeStr'] as String,
            style: const TextStyle(
              color: VSPColors.textSecondary,
              fontSize: VspTypeSize.micro,
              fontWeight: FontWeight.w500,
            ),
          )
        : null;
    final nightText = slot['nightLabel'] as String?;
    final nightLabel = nightText != null && nightText.isNotEmpty
        ? Text(
            nightText,
            style: const TextStyle(
              color: VSPColors.warning,
              fontWeight: FontWeight.bold,
              fontSize: VspTypeSize.tiny,
            ),
          )
        : null;
    final card = OwnerSlotCard(slot: slot);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleTap(context),
      onLongPress: () => _handleTap(context),
      child: LayoutBuilder(builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(VspTypeSize.label) > 16;
        if (constraints.maxWidth < 315 || largeText) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: VSPSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [timeLabel, if (endLabel != null) endLabel, if (nightLabel != null) nightLabel],
              ),
              const SizedBox(height: VSPSpacing.xs),
              card,
            ],
          );
        }
        return Row(
          crossAxisAlignment: isMerged ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 75,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  timeLabel,
                  if (endLabel != null) ...[const SizedBox(height: VspSpace.hairline), endLabel],
                  if (nightLabel != null) ...[const SizedBox(height: VspSpace.hairline), nightLabel],
                ],
              ),
            ),
            Expanded(child: card),
          ],
        );
      }),
    );
  }

  Future<void> _handleTap(BuildContext context) async {
    if (slot['type'] == 'maintenance') {
      HapticFeedback.lightImpact();
      final isAr = Localizations.localeOf(context).languageCode == 'ar';
      VSPFeedback.showInfo(
        context,
        isAr
            ? 'هذه الفترة مقفولة للصيانة ولا يمكن تعديلها من هنا.'
            : 'This period is locked for maintenance and cannot be edited here.',
      );
      return;
    }
    if (slot['type'] == 'empty') {
      final now = VSPTimeService.now;
      final DateTime? slotTime = slot['slotTime'] as DateTime?;
      final bool isPast = slotTime != null && now.isAfter(slotTime.add(const Duration(minutes: 15)));

      if (isPast) {
        HapticFeedback.lightImpact();
        final isAr = Localizations.localeOf(context).languageCode == 'ar';
        VSPFeedback.showWarning(
          context,
          isAr
              ? 'هذا الموعد منقضي، يرجى اختيار موعد قادم.'
              : 'This slot has expired. Please choose an upcoming slot.',
        );
        return;
      }

      final shiftDate = baseDate.add(Duration(days: selectedDayIndex));
      final startTime = slotTime;
      if (startTime == null) return;

      String nextObstacleType = 'none';
      DateTime? nextObstacleTime;
      final startIdx = allRawSlots.indexWhere((row) {
        final slotStart = row['slotTime'] as DateTime?;
        return slotStart?.isAtSameMomentAs(startTime) == true;
      });
      if (startIdx < 0) return;

      var cursor = startTime;
      for (var i = startIdx; i < allRawSlots.length; i++) {
        final row = allRawSlots[i];
        final from = row['slotTime'] as DateTime?;
        final until = row['slotEndTime'] as DateTime?;
        if (from == null || until == null || !from.isAtSameMomentAs(cursor) || !until.isAfter(from)) break;
        if (row['type'] != 'empty') {
          nextObstacleType = row['type'] == 'break' ? 'break' : 'booking';
          nextObstacleTime = from;
          break;
        }
        cursor = until;
      }
      final maxAvailableMinutes = cursor.difference(startTime).inMinutes;
      if (maxAvailableMinutes <= 0) return;
      if (nextObstacleType == 'none') {
        nextObstacleType = 'closing';
        nextObstacleTime = cursor;
      }
      final endTime = startTime.add(Duration(minutes: maxAvailableMinutes < 60 ? maxAvailableMinutes : 60));

      final booked = await QuickPhoneBookingModal.show(
        context,
        stadium: selectedStadium,
        date: shiftDate,
        slotTime: slot['time'] as String,
        startTime: startTime,
        endTime: endTime,
        defaultPrice: selectedStadium.pricePerHour,
        maxAvailableMinutes: maxAvailableMinutes,
        nextObstacleType: nextObstacleType,
        nextObstacleTime: nextObstacleTime,
        initialDraft: initialDraft,
        onChooseAnotherSlot: onChooseAnotherSlot,
      );

      if (booked == true) {
        onQuickBookingDone();
      }
    } else if (slot['isManaged'] == true) {
      onShowBookingModal(isEdit: true, slot: slot, stadium: selectedStadium);
    }
  }
}
