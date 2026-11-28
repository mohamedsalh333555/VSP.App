import 'package:flutter/material.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';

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

/// Architectural Metallic Gold / Silver / Bronze podium card for Top 3 competitive teams.
/// Strictly avoids green glow outside Home and emphasizes clear rank hierarchy without bloat.
class ChampionPodiumItem extends StatelessWidget {
  final int rank;
  final String name;
  final String logo;
  final int points;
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
    final metalColor = VSPDSGamification.podiumColor(rank);
    final height = isCenter ? 236.0 : 196.0;
    final ptsText = pointsLabel ?? AppLocalizations.of(context)!.pts;
    final displayName = name.replaceAll(RegExp(r'^\[[^\]]*\]\s*'), '').trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            gradient: VSPDSGamification.podiumGradient(rank),
            borderRadius: BorderRadius.circular(VSPRadius.lg),
            border: Border.all(
              color: metalColor.withValues(
                alpha: isCenter ? 0.85 : (isMyTeam ? 0.75 : 0.42),
              ),
              width: isCenter || isMyTeam ? 1.6 : 1.0,
            ),
            boxShadow: isCenter
                ? [
                    VSPDSElevation.strong,
                    BoxShadow(
                      color: metalColor.withValues(alpha: 0.16),
                      blurRadius: 18,
                      spreadRadius: 0,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : const [VSPShadow.subtle],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. Metallic Rank Crest + Your Team pill
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        badgeIcon,
                        color: metalColor,
                        size: isCenter ? 20 : 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '#$rank',
                        style: VSPTypography.numericStyle.copyWith(
                          color: metalColor,
                          fontWeight: FontWeight.w900,
                          fontSize: isCenter ? 14 : 12,
                        ),
                      ),
                    ],
                  ),
                  if (isMyTeam) ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: metalColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(VSPRadius.full),
                        border: Border.all(
                          color: metalColor.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        isArabic ? 'فريقك' : 'Your Team',
                        style: TextStyle(
                          color: metalColor,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // 2. Sculpted Team Monogram / Crest
              VspTeamMonogram(
                teamName: displayName,
                logoUrl: logo,
                size: isCenter ? 58 : 46,
                accentColor: metalColor,
                borderWidth: isCenter ? 2.0 : 1.5,
              ),

              // 3. Team Name (2 lines max so long Arabic names don't clip mid-word)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  displayName.isNotEmpty ? displayName : name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        fontSize: isCenter ? 12.5 : 11,
                      ),
                ),
              ),

              // 4. Prominent Ranking Points Pill + Rank Pedestal Base
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: VSPDSGamification.arenaDark.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(VSPRadius.full),
                      border: Border.all(
                        color: metalColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$points $ptsText',
                        style: VSPTypography.numericStyle.copyWith(
                          color: metalColor,
                          fontSize: isCenter ? 11.5 : 10.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
