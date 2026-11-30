import 'package:flutter/material.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';
import '../../../../data/models/team_gamification_models.dart';
import '../../../../shared/widgets/shields/vsp_shield_badge.dart';

/// Translates filter items (governorates and sports) according to current locale.
String championTranslateItem(BuildContext context, String item, {bool isSport = false}) {
  final isArabic = AppLocalizations.of(context)!.localeName == 'ar';
  if (item == 'All' || item == 'الكل') {
    return isArabic
        ? (isSport ? 'كافة الرياضات' : 'كل المحافظات')
        : (isSport ? 'All Sports' : 'All Governorates');
  }
  if (!isArabic) return item;
  if (EgyptGovernorates.sportsTranslations.containsKey(item)) {
    return EgyptGovernorates.getLocalizedSport(item, true);
  }
  return EgyptGovernorates.getLocalizedName(item, true);
}

/// Shared initial monogram badge displayed when a team logo is unavailable.
class ChampionInitialBadge extends StatelessWidget {
  final String letter;
  final Color accentColor;

  const ChampionInitialBadge({
    super.key,
    required this.letter,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.alphaBlend(
              accentColor.withValues(alpha: 0.16),
              VSPDSGamification.arenaElevated,
            ),
            VSPDSGamification.arenaDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: accentColor,
          fontWeight: FontWeight.w900,
          fontSize: 16,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Arena Prestige V3.2 Circular Medallion Podium Item for Top 3 teams.
/// Unites the 3D circular rank medallion (crown / silver hex / bronze laurel)
/// with the team's real club crest anchored cleanly at the medallion base.
class ChampionPodiumItem extends StatelessWidget {
  final int rank;
  final String name;
  final String logo;
  final int points;
  final TeamShieldTier? currentShield;
  final IconData badgeIcon;
  final Color borderColor;
  final Color bgColor;
  final bool isCenter;
  final String? pointsLabel;
  final bool isMyTeam;
  final VoidCallback? onTap;

  const ChampionPodiumItem({
    super.key,
    required this.rank,
    required this.name,
    required this.logo,
    required this.points,
    this.currentShield,
    required this.badgeIcon,
    required this.borderColor,
    required this.bgColor,
    this.isCenter = false,
    this.pointsLabel,
    this.isMyTeam = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isNarrow = MediaQuery.sizeOf(context).width < 350;
    final metalColor = switch (rank) {
      1 => VSPDSColors.tierImmortal,
      2 => VSPDSGamification.podiumSilver,
      _ => VSPDSGamification.podiumBronze,
    };

    final double discSize = switch (rank) {
      1 => isNarrow ? 54.0 : 62.0,
      2 => isNarrow ? 44.0 : 48.0,
      _ => isNarrow ? 40.0 : 44.0,
    };
    final double medalImgSize = switch (rank) {
      1 => isNarrow ? 40.0 : 48.0,
      2 => isNarrow ? 32.0 : 38.0,
      _ => isNarrow ? 28.0 : 34.0,
    };
    final double crestSize = switch (rank) {
      1 => isNarrow ? 28.0 : 32.0,
      _ => isNarrow ? 24.0 : 28.0,
    };

    final ptsText = pointsLabel ?? AppLocalizations.of(context)!.pts;
    final displayName = name.replaceAll(RegExp(r'^\[[^\]]*\]\s*'), '').trim();
    final medalAsset = VSPDSGamificationAssets.podiumAssetForRank(rank);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // 1. Circular 3D Rank Medallion + Anchored Team Club Crest
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: discSize,
                    height: discSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.4),
                        colors: [
                          metalColor.withValues(alpha: rank == 1 ? 0.44 : 0.36),
                          VSPDSGamification.podiumSurface(rank)
                              .withValues(alpha: 0.65),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.62, 1.0],
                      ),
                      border: Border.all(
                        color: metalColor.withValues(
                          alpha: rank == 1 ? 0.62 : 0.48,
                        ),
                        width: rank == 1 ? 2.0 : 1.5,
                      ),
                      boxShadow: const [VSPDSElevation.strong],
                    ),
                    alignment: Alignment.center,
                    child: Image.asset(
                      medalAsset,
                      width: medalImgSize,
                      height: medalImgSize,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, __, ___) => Icon(
                        badgeIcon,
                        color: metalColor,
                        size: medalImgSize * 0.6,
                      ),
                    ),
                  ),
                  // Team emblem anchored cleanly at bottom-center of medallion
                  Positioned(
                    bottom: -(crestSize * 0.30),
                    child: Container(
                      width: crestSize + 4,
                      height: crestSize + 4,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: VSPDSGamification.arenaSurface,
                      ),
                      padding: const EdgeInsets.all(2),
                      child: VspTeamMonogram(
                        teamName: displayName,
                        logoUrl: logo,
                        size: crestSize,
                        accentColor: metalColor,
                        borderWidth: 1.2,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: crestSize * 0.38 + 4),

              // 2. Rank Tag (#1 / #2 / #3) + Optional "Your Team" pill
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '#$rank',
                      style: VSPTypography.numericStyle.copyWith(
                        color: metalColor,
                        fontWeight: FontWeight.w900,
                        fontSize: rank == 1 ? 11.5 : 10,
                      ),
                    ),
                  ),
                  if (isMyTeam) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: metalColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(VSPRadius.full),
                        border: Border.all(
                          color: metalColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        isArabic ? 'فريقك' : 'You',
                        style: TextStyle(
                          color: metalColor,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 2),

              // 3. Team Name (1 line clean, ellipsis on long names)
              Text(
                displayName.isNotEmpty ? displayName : name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                      fontSize: isNarrow ? 10.5 : 11.5,
                    ),
              ),

              const SizedBox(height: 4),

              if (currentShield != null) ...[
                VspShieldBadge(
                  tier: currentShield!,
                  size: 24,
                  isArabic: isArabic,
                ),
                const SizedBox(height: 4),
              ],
              // 4. Points Pill (LTR isolated)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isNarrow ? 6 : 8,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: rank == 1
                      ? metalColor.withValues(alpha: 0.12)
                      : VSPDSColors.white08,
                  borderRadius: BorderRadius.circular(VSPRadius.full),
                  border: Border.all(
                    color: rank == 1
                        ? metalColor.withValues(alpha: 0.42)
                        : VSPDSColors.white12,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '$points $ptsText',
                      style: VSPTypography.numericStyle.copyWith(
                        color: rank == 1 ? metalColor : VSPColors.textPrimary,
                        fontSize: isNarrow ? 9.0 : 10.0,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
