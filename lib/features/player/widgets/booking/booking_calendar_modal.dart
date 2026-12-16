import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/primary_button.dart';

/// يعرض نافذة التقويم الشهري لاختيار موعد الحجز
void showBookingCalendarModal({
  required BuildContext context,
  required DateTime initialDate,
  required ValueChanged<DateTime> onDateSelected,
}) {
  final l10n = AppLocalizations.of(context)!;
  showDialog(
    context: context,
    builder: (context) {
      DateTime tempSelectedDate = initialDate;
      DateTime currentMonth = DateTime(initialDate.year, initialDate.month);
      final DateTime todayMonth = DateTime(
        DateTime.now().year,
        DateTime.now().month,
      );
      final DateTime maxMonth = DateTime(
        DateTime.now().year,
        DateTime.now().month + 3,
      );

      return StatefulBuilder(
        builder: (context, setModalState) {
          final locale = Localizations.localeOf(context).toString();
          final cellExtent =
              MediaQuery.textScalerOf(
                context,
              ).scale(VspTypeSize.body).clamp(0.0, 40.0).toDouble() +
              VSPSpacing.md;
          return Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(VSPSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(
                            Iconsax.arrow_left_2_copy,
                            color: currentMonth.isAfter(todayMonth)
                                ? VSPColors.textSecondary
                                : VSPColors.textSecondary.withValues(
                                    alpha: 0.25,
                                  ),
                          ),
                          onPressed: currentMonth.isAfter(todayMonth)
                              ? () {
                                  setModalState(() {
                                    currentMonth = DateTime(
                                      currentMonth.year,
                                      currentMonth.month - 1,
                                    );
                                  });
                                }
                              : null,
                        ),
                        Expanded(
                          child: Text(
                            DateFormat(
                              'MMMM yyyy',
                              Localizations.localeOf(context).toString(),
                            ).format(currentMonth),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Iconsax.arrow_right_1_copy,
                            color: currentMonth.isBefore(maxMonth)
                                ? VSPColors.textSecondary
                                : VSPColors.textSecondary.withValues(
                                    alpha: 0.25,
                                  ),
                          ),
                          onPressed: currentMonth.isBefore(maxMonth)
                              ? () {
                                  setModalState(() {
                                    currentMonth = DateTime(
                                      currentMonth.year,
                                      currentMonth.month + 1,
                                    );
                                  });
                                }
                              : null,
                        ),
                      ],
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: VSPSpacing.sm,
                        horizontal: VSPSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: VSPColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(VSPRadius.md),
                        border: Border.all(
                          color: VSPColors.accent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Iconsax.calendar_1_copy,
                            color: VSPColors.accent,
                            size: 18,
                          ),
                          const SizedBox(width: VSPSpacing.sm),
                          Flexible(
                            child: Text(
                              '${Localizations.localeOf(context).languageCode == 'ar' ? 'تاريخ الحجز: ' : 'Booking Date: '}${DateFormat('EEEE, d MMMM yyyy', Localizations.localeOf(context).toString()).format(tempSelectedDate)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: VspTypeSize.bodySmall,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: VSPSpacing.lg),
                    GridView.builder(
                      shrinkWrap: true,
                      primary: false,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisExtent: cellExtent < 44 ? 44 : cellExtent,
                        mainAxisSpacing: VSPSpacing.xs,
                        crossAxisSpacing: VSPSpacing.xs,
                      ),
                      itemCount:
                          DateTime(
                            currentMonth.year,
                            currentMonth.month + 1,
                            0,
                          ).day +
                          (DateTime(
                                currentMonth.year,
                                currentMonth.month,
                                1,
                              ).weekday -
                              1),
                      itemBuilder: (context, index) {
                        final firstWeekday = DateTime(
                          currentMonth.year,
                          currentMonth.month,
                          1,
                        ).weekday;
                        final dayOffset = index - (firstWeekday - 1);
                        if (dayOffset < 0) return const SizedBox();
                        final day = dayOffset + 1;
                        final date = DateTime(
                          currentMonth.year,
                          currentMonth.month,
                          day,
                        );
                        final isSelected =
                            date.year == tempSelectedDate.year &&
                            date.month == tempSelectedDate.month &&
                            date.day == tempSelectedDate.day;
                        final isPastDate = date.isBefore(
                          DateTime.now().copyWith(
                            hour: 0,
                            minute: 0,
                            second: 0,
                            millisecond: 0,
                            microsecond: 0,
                          ),
                        );

                        final VoidCallback? select = isPastDate
                            ? null
                            : () =>
                                  setModalState(() => tempSelectedDate = date);
                        return Semantics(
                          label: DateFormat.yMMMMEEEEd(locale).format(date),
                          selected: isSelected,
                          enabled: !isPastDate,
                          button: true,
                          onTap: select,
                          excludeSemantics: true,
                          child: InkWell(
                            key: ValueKey('booking-calendar-day-$day'),
                            onTap: select,
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? VSPColors.accent
                                    : (isPastDate
                                          ? VSPColors.surfaceAlt
                                          : Colors.transparent),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$day',
                                style: TextStyle(
                                  color: isSelected
                                      ? VSPColors.background
                                      : (isPastDate
                                            ? VSPColors.textSecondary
                                                  .withValues(alpha: 0.5)
                                            : VSPColors.textSecondary),
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: VSPSpacing.xxl),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            text: l10n.cancel,
                            onPressed: () => Navigator.pop(context),
                            color: VSPColors.surfaceAlt,
                            textColor: VSPColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: VSPSpacing.md),
                        Expanded(
                          child: PrimaryButton(
                            text: l10n.apply,
                            onPressed: () {
                              onDateSelected(tempSelectedDate);
                              Navigator.pop(context);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
