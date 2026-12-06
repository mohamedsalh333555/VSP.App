import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final radius = BorderRadius.circular(VSPRadius.full);
    return Container(
      padding: const EdgeInsets.all(VSPSpacing.xs),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: radius,
        border: Border.all(color: VSPColors.divider, width: 0.5),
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
                    : const Duration(milliseconds: 180),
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
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: VSPSpacing.xs,
                      vertical: VSPSpacing.sm,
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
