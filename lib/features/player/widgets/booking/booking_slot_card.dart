import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import 'booking_slot_models.dart';

/// بطاقة تمثيل شريحة زمنية مفردة مع كافة حالاتها البصرية والتفاعلية
class BookingSlotCard extends StatelessWidget {
  final TimeSlotItem slotItem;
  final bool isBooked;
  final bool isPast;
  final bool isSelected;
  final bool isCurrentOngoing;
  final bool isNextAvailable;
  final bool isFirstOvernightSlot;
  final String nextDayName;
  final VoidCallback onTap;

  const BookingSlotCard({
    super.key,
    required this.slotItem,
    required this.isBooked,
    required this.isPast,
    required this.isSelected,
    required this.isCurrentOngoing,
    required this.isNextAvailable,
    required this.isFirstOvernightSlot,
    required this.nextDayName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final enabled = !isBooked && !isPast;
    final status = isBooked
        ? (isArabic ? 'محجوز' : 'Booked')
        : isCurrentOngoing
            ? (isArabic ? 'الآن' : 'Now')
            : isNextAvailable
                ? (isArabic ? 'الأقرب' : 'Next available')
                : isPast
                    ? (isArabic ? 'منقضي' : 'Past')
                    : null;
    final statusColor = isBooked
        ? VSPColors.error
        : isCurrentOngoing
            ? VSPColors.warning
            : VSPColors.textSecondary;
    final timeColor = isBooked
        ? VSPColors.error
        : isPast
            ? VSPColors.textMuted
            : VSPColors.textPrimary;

    final slotWidget = Semantics(
      button: true,
      enabled: enabled,
      selected: isSelected,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          margin: const EdgeInsets.only(bottom: VSPSpacing.sm),
          padding: const EdgeInsets.symmetric(
            vertical: VSPSpacing.md,
            horizontal: VSPSpacing.md,
          ),
          decoration: BoxDecoration(
            color: isSelected ? VSPColors.surfaceAlt : VSPColors.surface,
            borderRadius: BorderRadius.circular(VSPRadius.md),
            border: Border.all(
              color: isSelected ? VSPColors.textSecondary : VSPColors.divider,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: VSPSpacing.sm,
            runSpacing: VSPSpacing.xs,
            children: [
              if (isSelected)
                const Icon(Iconsax.tick_circle_copy, size: 18, color: VSPColors.textPrimary),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${slotItem.startTime} – ${slotItem.endTime}',
                  textAlign: TextAlign.center,
                  style: VSPTypography.numericStyle.copyWith(
                    color: timeColor,
                    fontSize: 15,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    decoration: enabled ? TextDecoration.none : TextDecoration.lineThrough,
                  ),
                ),
              ),
              if (status != null)
                Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (isFirstOvernightSlot) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 10, right: 4, left: 4),
            child: Text(
              isArabic ? 'بعد منتصف الليل ($nextDayName)' : 'After Midnight ($nextDayName)',
              style: const TextStyle(
                color: VSPColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          slotWidget,
        ],
      );
    }

    return slotWidget;
  }
}
