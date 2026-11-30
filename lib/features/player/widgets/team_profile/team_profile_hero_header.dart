import 'package:flutter/material.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../data/models/team_gamification_models.dart';
import '../../../../shared/widgets/shields/vsp_shield_badge.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';
import '../../../../shared/widgets/vsp_reward_reveal_overlay.dart';

/// Public Team Profile hero banner combining team crest, localized location/sport, and 3D shield prestige.
class TeamProfileHeroHeader extends StatelessWidget {
  final Team team;
  final TeamShieldTier? currentShield;
  final double? seasonXp;
  final int? monthlyRank;
  final int? monthlyPoints;

  const TeamProfileHeroHeader({
    super.key,
    required this.team,
    this.currentShield,
    this.seasonXp,
    this.monthlyRank,
    this.monthlyPoints,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final effectiveShield =
        currentShield ?? TeamShieldTier.fromCode(team.currentShield);

    final govLabel =
        EgyptGovernorates.getLocalizedName(team.governorate, isArabic);
    final sportLabel =
        EgyptGovernorates.getLocalizedSport(team.sportType, isArabic);

    return Row(
      children: [
        VspTeamMonogram(teamName: team.name, logoUrl: team.logoUrl, size: 52),
        const SizedBox(width: VSPSpacing.md),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(team.name, style: Theme.of(context).textTheme.titleLarge),
            Text('$govLabel · $sportLabel'),
            if (monthlyRank != null)
              Text([isArabic ? 'المركز $monthlyRank هذا الشهر' : 'Rank $monthlyRank this month', if (monthlyPoints != null) (isArabic ? '$monthlyPoints نقطة' : '$monthlyPoints pts')].join(' · ')),
          ],
        )),
        InkWell(
          onTap: effectiveShield == TeamShieldTier.none || currentShield == null
              ? null
              : () => VspRewardRevealOverlay.show(
                    context,
                    title: effectiveShield.label(isArabic),
                    subtitle: '${seasonXp ?? team.currentSeasonXp} XP',
                    badgeLabel: isArabic ? 'درع الموسم' : 'Season shield',
                    shieldTier: effectiveShield,
                    accentColor: effectiveShield.primaryColor,
                    isArabic: isArabic,
                  ),
          child: VspShieldBadge(tier: effectiveShield, size: 44, showLabel: true, isArabic: isArabic),
        ),
      ],
    );
  }
}
