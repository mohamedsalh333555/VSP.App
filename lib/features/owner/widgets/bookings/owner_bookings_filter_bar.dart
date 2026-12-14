import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';

/// Top bar with Stadium selector dropdown, Month/Year date picker button, and 14-day horizontal strip.
class OwnerBookingsFilterBar extends StatelessWidget {
  final List<Stadium> stadiums;
  final Stadium? selectedStadium;
  final DateTime baseDate;
  final int selectedDayIndex;
  final ValueChanged<Stadium> onStadiumChanged;
  final VoidCallback onSelectDate;
  final ValueChanged<int> onDaySelected;

  const OwnerBookingsFilterBar({
    super.key,
    required this.stadiums,
    required this.selectedStadium,
    required this.baseDate,
    required this.selectedDayIndex,
    required this.onStadiumChanged,
    required this.onSelectDate,
    required this.onDaySelected,
  });

  static const _surface = BoxDecoration(
    color: VSPColors.surface,
    borderRadius: BorderRadius.all(Radius.circular(VSPRadius.md)),
    border: Border.fromBorderSide(BorderSide(color: VSPColors.divider)),
  );

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final largeText =
        MediaQuery.textScalerOf(context).scale(VspTypeSize.bodySmall) > 17;
    final date = baseDate.add(Duration(days: selectedDayIndex));
    final stadiumSelector = stadiums.isEmpty
        ? const SizedBox.shrink()
        : Container(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md),
            decoration: _surface,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Stadium>(
                value: selectedStadium,
                dropdownColor: VSPColors.surface,
                icon: const Icon(
                  Iconsax.arrow_down_1_copy,
                  color: VSPColors.accent,
                  size: 16,
                ),
                isExpanded: true,
                items: stadiums
                    .map(
                      (stadium) => DropdownMenuItem(
                        value: stadium,
                        child: Text(
                          stadium.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (stadium) {
                  if (stadium != null) onStadiumChanged(stadium);
                },
              ),
            ),
          );
    final calendarButton = OutlinedButton.icon(
      key: const ValueKey('owner-bookings-calendar'),
      onPressed: onSelectDate,
      icon: const Icon(Iconsax.calendar_1_copy, size: 16),
      label: Text(
        DateFormat.yMMMM(locale).format(date),
        textAlign: TextAlign.center,
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, kMinInteractiveDimension),
        backgroundColor: VSPColors.surface,
        foregroundColor: VSPColors.textPrimary,
        side: const BorderSide(color: VSPColors.divider),
      ),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(VSPSpacing.md),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 310 || largeText) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    stadiumSelector,
                    const SizedBox(height: VSPSpacing.sm),
                    calendarButton,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: stadiumSelector),
                  const SizedBox(width: VSPSpacing.md),
                  Flexible(child: calendarButton),
                ],
              );
            },
          ),
        ),

        // 3. 14-Day Horizontal Calendar Strip
        SizedBox(
          height: largeText ? 104 : 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md),
            physics: const BouncingScrollPhysics(),
            itemCount: 14,
            itemBuilder: (context, index) {
              final date = baseDate.add(Duration(days: index));
              final bool isSelected = index == selectedDayIndex;
              final dayName = DateFormat.E(locale).format(date);

              return Semantics(
                button: true,
                selected: isSelected,
                label: DateFormat.yMMMMEEEEd(locale).format(date),
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => onDaySelected(index),
                  borderRadius: BorderRadius.circular(VSPRadius.md),
                  child: Container(
                    width: largeText ? 104 : 72,
                    margin: const EdgeInsetsDirectional.only(
                      end: VSPSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? VSPColors.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(VSPRadius.md),
                      border: Border.all(
                        color: isSelected
                            ? VSPColors.accent
                            : VSPColors.divider,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            color: isSelected
                                ? VSPColors.background
                                : VSPColors.textPrimary,
                            fontSize: VspTypeSize.headline,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: VspSpace.hairline),
                        Text(
                          dayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? VSPColors.background
                                : VSPColors.textSecondary,
                            fontSize: VspTypeSize.caption,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: VspSpace.compact),
        const Divider(color: VSPColors.divider, thickness: 1),
      ],
    );
  }
}
