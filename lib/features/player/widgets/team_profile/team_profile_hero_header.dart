import 'package:flutter/material.dart';

import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../data/models/team_gamification_models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/shields/vsp_shield_badge.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';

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
    final governorate =
        EgyptGovernorates.getLocalizedName(team.governorate, isArabic);
    final sport = EgyptGovernorates.getLocalizedSport(team.sportType, isArabic);
    final shieldTitle = effectiveShield.label(isArabic);
    final shieldAction = isArabic ? 'عرض درع الموسم' : 'View season shield';
    final theme = Theme.of(context).textTheme;

    return Row(
      children: [
        VspTeamMonogram(teamName: team.name, logoUrl: team.logoUrl),
        const SizedBox(width: VSPSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(team.name, style: theme.titleLarge),
              Text('$governorate · $sport', style: theme.bodySmall),
              if (monthlyRank != null)
                Text(
                  [
                    isArabic
                        ? 'المركز $monthlyRank هذا الشهر'
                        : 'Rank $monthlyRank this month',
                    if (monthlyPoints != null)
                      isArabic ? '$monthlyPoints نقطة' : '$monthlyPoints pts',
                  ].join(' · '),
                  style: theme.bodySmall,
                ),
            ],
          ),
        ),
        const SizedBox(width: VSPSpacing.sm),
        if (currentShield != null && effectiveShield != TeamShieldTier.none)
          Tooltip(
            message: shieldAction,
            child: InkWell(
              key: const ValueKey('public-season-shield'),
              borderRadius: BorderRadius.circular(VSPRadius.card),
              onTap: () => _showShield(context, effectiveShield, isArabic),
              child: SizedBox(
                width: 64,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VspShieldBadge(
                      tier: effectiveShield,
                      size: 44,
                      isArabic: isArabic,
                    ),
                    Text(
                      shieldTitle,
                      textAlign: TextAlign.center,
                      style: theme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          VspShieldBadge(tier: effectiveShield, size: 44, isArabic: isArabic),
      ],
    );
  }

  Future<void> _showShield(
    BuildContext context,
    TeamShieldTier tier,
    bool isArabic,
  ) {
    final close = AppLocalizations.of(context)!.close;
    final xp = (seasonXp ?? team.currentSeasonXp).toStringAsFixed(0);
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VSPColors.surface,
        scrollable: true,
        title: Text(
          isArabic ? 'درع الموسم' : 'Season shield',
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VspShieldBadge(
              tier: tier,
              size: 110,
              animateReveal: !MediaQuery.disableAnimationsOf(dialogContext),
              isArabic: isArabic,
            ),
            const SizedBox(height: VSPSpacing.md),
            Text(tier.label(isArabic), textAlign: TextAlign.center),
            Text(isArabic ? '$xp نقطة خبرة' : '$xp XP'),
          ],
        ),
        actions: [
          PrimaryButton(
            text: close,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }
}
