import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../shared/widgets/vsp_surface_style.dart';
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

    final rangeLabel = '${slotItem.startTime} – ${slotItem.endTime}';
    // Keep each time with its own AM/PM suffix. A single forced LTR run
    // reorders Arabic period markers between the start and end times.
    final visibleRange = isArabic
        ? '\u2067${slotItem.startTime}\u2069 – \u2067${slotItem.endTime}\u2069'
        : rangeLabel;

    final slotWidget = Semantics(
      button: true,
      enabled: enabled,
      selected: isSelected,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : VSPDSMotion.surfaceSelection,
          constraints: const BoxConstraints(minHeight: VSPDSizes.touchTarget),
          alignment: Alignment.center,
          margin: const EdgeInsets.only(bottom: VSPDSSpacing.xs),
          padding: const EdgeInsets.symmetric(
            vertical: VSPDSSpacing.sm,
            horizontal: VSPDSSpacing.md,
          ),
          decoration: VspSurfaceStyle.card(selected: isSelected),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: VSPDSSpacing.xs,
            runSpacing: VSPDSSpacing.xxs,
            children: [
              if (isSelected)
                const Icon(
                  Iconsax.tick_circle_copy,
                  size: 18,
                  color: VSPColors.accent,
                ),
              Text(
                visibleRange,
                semanticsLabel: rangeLabel,
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
                textAlign: TextAlign.center,
                style: VSPTypography.numericStyle.copyWith(
                  color: timeColor,
                  fontSize: VSPDSTypeScale.numericControl,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  decoration: enabled
                      ? TextDecoration.none
                      : TextDecoration.lineThrough,
                ),
              ),
              if (status != null)
                Text(
                  status,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: statusColor,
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
            padding: const EdgeInsetsDirectional.only(
              top: VSPDSSpacing.md,
              bottom: VSPDSSpacing.xs,
              start: VSPDSSpacing.xxs,
              end: VSPDSSpacing.xxs,
            ),
            child: Text(
              isArabic
                  ? 'بعد منتصف الليل ($nextDayName)'
                  : 'After Midnight ($nextDayName)',
              style: const TextStyle(
                color: VSPColors.textPrimary,
                fontSize: VSPDSTypeScale.sectionLabel,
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
