import 'package:flutter/material.dart';
import '../../../../shared/widgets/vsp_segmented_tabs.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';

/// Pill-segmented switcher tabs for Championship Details (Matches, Scorers, Rules).
class ChampionshipPillTabBar extends StatelessWidget {
  final TabController tabController;

  const ChampionshipPillTabBar({super.key, required this.tabController});

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final compact = MediaQuery.sizeOf(context).width < 380 &&
        MediaQuery.textScalerOf(context).scale(14) > 18;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md),
      child: AnimatedBuilder(
        animation: tabController,
        builder: (context, _) => VspSegmentedTabs(
          labels: isArabic
              ? const ['المباريات', 'الترتيب', 'القواعد']
              : compact
                  ? const ['Games', 'Table', 'Rules']
                  : const ['Matches', 'Standings', 'Rules'],
          selectedIndex: tabController.index,
          onSelected: (index) => tabController.animateTo(index),
        ),
      ),
    );
  }
}
