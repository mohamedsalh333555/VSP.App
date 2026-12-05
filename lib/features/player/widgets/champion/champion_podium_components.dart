import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../l10n/app_localizations.dart';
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

/// Initial letter badge displayed when image is unavailable.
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
      color: VSPColors.surfaceAlt,
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: accentColor,
          fontWeight: FontWeight.w900,
          fontSize: 18,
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

/// Podium item widget for the top three teams.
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
  });

  @override
  Widget build(BuildContext context) {
    final height = isCenter ? 260.0 : 210.0;
    final initialLetter = name.trim().isNotEmpty
        ? name.trim().split(' ').last.substring(0, 1).toUpperCase()
        : 'V';
    final ptsText = pointsLabel ?? AppLocalizations.of(context)!.pts;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(
          color: isMyTeam
              ? VSPColors.accent
              : borderColor.withValues(alpha: isCenter ? 0.9 : 0.4),
          width: isMyTeam || isCenter ? 2 : 1,
        ),
        boxShadow: (isCenter || isMyTeam)
            ? [
                VSPShadow.strong,
                BoxShadow(
                  color: VSPColors.accent.withValues(alpha: isMyTeam ? 0.4 : 0.25),
                  blurRadius: 16,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                )
              ]
            : const [VSPShadow.subtle],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top Crown / Medal Icon & Optional My Team Badge
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(badgeIcon, color: isMyTeam ? VSPColors.accent : borderColor, size: isCenter ? 24 : 18),
              if (isMyTeam) ...[
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: VSPColors.accent,
                    borderRadius: BorderRadius.circular(VSPRadius.full),
                  ),
                  child: Text(
                    isArabic ? 'فريقك' : 'Your Team',
                    style: const TextStyle(color: Colors.black, fontSize: 8.5, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ],
          ),

          // Team crest is the hero; rank markers remain separate.
          ChampionPodiumCrest(
            logo: logo,
            initials: initialLetter,
            size: isCenter ? 70 : 56,
            color: borderColor,
          ),

          // Name
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: isCenter ? 13 : 11,
                  ),
            ),
          ),

          if (currentShield != null && currentShield != TeamShieldTier.none)
            VspShieldBadge(tier: currentShield!, size: 36, isArabic: isArabic),

          // Points Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: borderColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(VSPRadius.sm),
            ),
            child: Text(
              '$points $ptsText',
              style: VSPTypography.numericStyle.copyWith(
                color: isCenter ? VSPColors.accent : Colors.white70,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Rank Pill Badge at Bottom
          Container(
            width: isCenter ? 36 : 28,
            height: isCenter ? 36 : 28,
            decoration: BoxDecoration(
              color: isCenter ? VSPColors.accent : VSPColors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: VSPTypography.numericStyle.copyWith(
                color: isCenter ? Colors.black : Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: isCenter ? 18 : 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
