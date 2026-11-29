import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../data/models/team_gamification_models.dart';
import '../../../../shared/widgets/shields/vsp_shield_badge.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';

/// Public Team Profile hero banner combining team crest, localized location/sport, and 3D shield prestige.
class TeamProfileHeroHeader extends StatelessWidget {
  final Team team;
  final TeamShieldTier? currentShield;
  final int? monthlyRank;

  const TeamProfileHeroHeader({
    super.key,
    required this.team,
    this.currentShield,
    this.monthlyRank,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final effectiveShield =
        currentShield ?? TeamShieldTier.fromCode(team.currentShield);
    final tierColor = effectiveShield.primaryColor;
    final govLabel =
        EgyptGovernorates.getLocalizedName(team.governorate, isArabic);
    final sportLabel =
        EgyptGovernorates.getLocalizedSport(team.sportType, isArabic);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.lg),
      decoration: BoxDecoration(
        gradient: VSPDSGamification.shieldSurfaceGradient(tierColor),
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(
          color: effectiveShield == TeamShieldTier.none
              ? VSPDSColors.white12
              : tierColor.withValues(alpha: 0.42),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              VspTeamMonogram(
                teamName: team.name,
                logoUrl: team.logoUrl,
                size: 84,
                accentColor: tierColor,
                borderWidth: 2,
              ),
              if (effectiveShield != TeamShieldTier.none) ...[
                const SizedBox(width: 14),
                VspShieldBadge(
                  tier: effectiveShield,
                  size: 72,
                  showGlow: true,
                  isArabic: isArabic,
                ),
              ],
            ],
          ),
          const SizedBox(height: VSPSpacing.md),
          Text(
            team.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: VSPColors.white,
                ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Iconsax.location_copy,
                color: VSPColors.textSecondary,
                size: 14,
              ),
              const SizedBox(width: 5),
              Text(
                '$govLabel • $sportLabel',
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: VSPSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: tierColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(VSPRadius.full),
              border: Border.all(
                color: tierColor.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                VspShieldBadge(
                  tier: effectiveShield,
                  size: 20,
                  showGlow: false,
                  isArabic: isArabic,
                ),
                const SizedBox(width: 6),
                Text(
                  effectiveShield.label(isArabic),
                  style: TextStyle(
                    color: tierColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (monthlyRank != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    isArabic
                        ? '• الترتيب الشهري #$monthlyRank'
                        : '• Monthly #$monthlyRank',
                    style: const TextStyle(
                      color: VSPColors.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
