import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';

/// Neutral segmented navigation. Reserve neon for the primary action.
class OwnerProSegmentedTabs extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final bool isArabic;

  const OwnerProSegmentedTabs({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(VSPDSSpacing.xxs),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.md),
      ),
      child: Row(
        children: [
          _buildTabButton(
            title: isArabic ? 'التشغيل اليومي' : 'Operations',
            index: 0,
          ),
          _buildTabButton(
            title: isArabic ? 'التحليلات' : 'Insights',
            index: 1,
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({required String title, required int index}) {
    final selected = selectedIndex == index;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: TextButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            onTabSelected(index);
          },
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(
              horizontal: VSPSpacing.xs,
              vertical: VSPSpacing.sm,
            ),
            backgroundColor: selected
                ? VSPDSSemanticColors.surfaceElevated
                : Colors.transparent,
            foregroundColor: selected
                ? VSPColors.textPrimary
                : VSPColors.textSecondary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(VSPRadius.sm),
            ),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
