import 'package:flutter/material.dart';
import '../../../../shared/widgets/vsp_segmented_tabs.dart';

/// Owner dashboard segmented navigation — approved pill selection.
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
    return VspSegmentedTabs(
      labels: isArabic ? const ['التشغيل اليومي', 'التحليلات'] : const ['Operations', 'Insights'],
      selectedIndex: selectedIndex,
      onSelected: onTabSelected,
    );
  }
}
