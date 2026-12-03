import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/tokens/vsp_design_tokens.dart';
import '../../core/ui/tokens/vsp_tokens.dart';

/// Shared charcoal pill navigation for peer views. Inherits RTL or LTR.
class VspSegmentedTabs extends StatelessWidget {
  const VspSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  }) : assert(labels.length > 1);

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(VSPDSRadius.full);
    return Container(
      padding: const EdgeInsets.all(VSPDSSpacing.xxs),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: radius,
        border: Border.all(
          color: VSPColors.divider,
          width: VSPDSBorders.segmentedTrack,
        ),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final selected = selectedIndex == index;
          return Expanded(
            child: Semantics(
              selected: selected,
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : VSPDSMotion.navigationSwitch,
                decoration: BoxDecoration(
                  color: selected ? VSPColors.accent : Colors.transparent,
                  borderRadius: radius,
                ),
                child: TextButton(
                  onPressed: () {
                    if (selected) return;
                    HapticFeedback.selectionClick();
                    onSelected(index);
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      0,
                      VSPDSAccessibility.minimumTapTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: VSPDSSpacing.xxs,
                      vertical: VSPDSSpacing.xs,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: radius),
                    foregroundColor: selected
                        ? VSPColors.background
                        : VSPColors.textSecondary,
                  ),
                  child: Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
