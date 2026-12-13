import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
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
          fontSize: VspTypeSize.title,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Displays a podium crest directly on the card, without a disc or ring.
class ChampionPodiumCrest extends StatelessWidget {
  final String logo;
  final String initials;
  final double size;
  final Color color;

  const ChampionPodiumCrest({
    super.key,
    required this.logo,
    required this.initials,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cleanLogo = logo.trim();
    final fallback = Center(
      child: Text(
        initials,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: TextStyle(
          color: color,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );

    return SizedBox.square(
      dimension: size,
      child: cleanLogo.isEmpty || cleanLogo.toLowerCase() == 'null'
          ? fallback
          : CachedNetworkImage(
              imageUrl: cleanLogo,
              width: size,
              height: size,
              fit: BoxFit.contain,
              memCacheWidth: (size * 2.5).round(),
              memCacheHeight: (size * 2.5).round(),
              placeholder: (_, __) => fallback,
              errorWidget: (_, __, ___) => fallback,
            ),
    );
  }
}

/// Arena podium item for the top three teams.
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

    final crestSize = switch (rank) {
      1 => isNarrow ? 60.0 : 70.0,
      2 => isNarrow ? 48.0 : 56.0,
      _ => isNarrow ? 46.0 : 54.0,
    };

    final ptsText = pointsLabel ?? AppLocalizations.of(context)!.pts;
    final displayName = name.replaceAll(RegExp(r'^\[[^\]]*\]\s*'), '').trim();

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
              // Team crest is the hero; rank and shield are shown below.
              ChampionPodiumCrest(
                logo: logo,
                initials: VspTeamMonogram.extractMonogram(displayName),
                size: crestSize,
                color: metalColor,
              ),

              const SizedBox(height: VspSpace.tight),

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
                    const SizedBox(width: VSPSpacing.xs),
                    Text(
                        isArabic ? 'فريقك' : 'You',
                        style: TextStyle(
                          color: metalColor,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: VspSpace.hairline),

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

              const SizedBox(height: VSPSpacing.xs),

              if (currentShield != null && currentShield != TeamShieldTier.none) ...[
                VspShieldBadge(
                  tier: currentShield!,
                  size: 36,
                  isArabic: isArabic,
                ),
                const SizedBox(height: VSPSpacing.xs),
              ],
              // 4. Points Pill (LTR isolated)
              FittedBox(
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
            ],
          ),
        ),
      ),
    );
  }
}
