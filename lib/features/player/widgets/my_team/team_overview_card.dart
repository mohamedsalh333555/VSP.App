import 'package:flutter/material.dart';

import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../shared/widgets/vsp_surface_style.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';

/// Presents the active team's identity and existing counters without querying data.
class TeamOverviewCard extends StatelessWidget {
  const TeamOverviewCard({
    super.key,
    required this.name,
    required this.logoUrl,
    required this.members,
    required this.wins,
    required this.titles,
    required this.isArabic,
  });

  final String name;
  final String? logoUrl;
  final int members;
  final int wins;
  final int titles;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stats = [
      (members, isArabic ? 'الأعضاء' : 'Members'),
      (wins, isArabic ? 'انتصارات' : 'Wins'),
      (titles, isArabic ? 'بطولات' : 'Titles'),
    ];
    return Container(
      padding: const EdgeInsets.all(VSPDSSpacing.cardPadding),
      decoration: VspSurfaceStyle.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            VspTeamMonogram(teamName: name, logoUrl: logoUrl, size: 64),
            const SizedBox(width: VSPDSSpacing.md),
            Expanded(child: Text(name, style: text.headlineSmall)),
          ]),
          const SizedBox(height: VSPDSSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (value, label) in stats)
                Expanded(child: Column(children: [
                  Text('$value', style: text.titleLarge, textAlign: TextAlign.center),
                  Text(label, style: text.labelSmall, textAlign: TextAlign.center),
                ])),
            ],
          ),
        ],
      ),
    );
  }
}
