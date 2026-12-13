import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter/material.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../core/ui/tokens/vsp_tokens.dart';
import '../../core/ui/tokens/vsp_type_size.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/models.dart';
import '../../data/models/team_gamification_models.dart';
import 'shields/vsp_shield_badge.dart';

class TeamCardHero extends StatelessWidget {
  final Team team;
  final bool isScreenshotMode;

  const TeamCardHero({
    super.key,
    required this.team,
    this.isScreenshotMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final shieldTier = TeamShieldTier.fromCode(team.currentShield);
    final winRate = team.matchesPlayed > 0
        ? '${(team.wins / team.matchesPlayed * 100).toStringAsFixed(0)}%'
        : '0%';
    final xpFormatted = team.currentSeasonXp % 1 == 0
        ? team.currentSeasonXp.toInt().toString()
        : team.currentSeasonXp.toStringAsFixed(1);

    return Container(
      width: isScreenshotMode ? 350 : double.infinity,
      constraints: const BoxConstraints(minHeight: 440, maxHeight: 520),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            VSPColors.surface,
            VSPColors.background,
            VSPColors.surfaceAlt,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: VSPColors.accent.withValues(alpha: 0.2),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
        border: Border.all(
          color: VSPColors.accent.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(VSPSpacing.xl),
            child: Column(
              children: [
                // 1. Top Section: Season XP, Shield Crest & Championships
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTopStat(isArabic ? 'خبرة الموسم' : 'SEASON XP', xpFormatted),
                    VspShieldBadge(tier: shieldTier, size: 46),
                    _buildTopStat(AppLocalizations.of(context)!.gldLabel, team.championshipsWon.toString(), isGold: true),
                  ],
                ),
                
                const SizedBox(height: VSPSpacing.md),
                
                // 2. Center Section: Logo
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: VSPColors.accent, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: VSPColors.accent.withValues(alpha: 0.4),
                        blurRadius: 15,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: team.logoUrl.isNotEmpty 
                        ? CachedNetworkImage(
                            imageUrl: team.logoUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 300,
                            memCacheHeight: 300,
                            placeholder: (_, __) => Container(color: VSPColors.surface),
                            errorWidget: (_, __, ___) => const Icon(Iconsax.security_safe_copy, size: 80, color: VSPColors.white),
                          )
                        : const Icon(Iconsax.security_safe_copy, size: 80, color: VSPColors.white),
                  ),
                ),
                
                const SizedBox(height: VSPSpacing.md),
                
                // 3. Team Name
                Text(
                  team.name.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: VspTypeSize.pageTitle,
                    fontWeight: FontWeight.w900,
                    color: VSPColors.textPrimary,
                    letterSpacing: 2,
                  ),
                ),
                
                // 4. Annual Shield Title
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: shieldTier.primaryColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(VSPRadius.sm),
                    border: Border.all(
                      color: shieldTier.primaryColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    shieldTier.label(isArabic).toUpperCase(),
                    style: TextStyle(
                      color: shieldTier.primaryColor,
                      fontSize: VspTypeSize.label,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                
                const Spacer(),
                const Divider(color: VSPColors.white12, thickness: 1),
                
                // 5. Grid Stats
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildGridStat(AppLocalizations.of(context)!.winRateLabel, winRate),
                    _buildGridStat(AppLocalizations.of(context)!.winsLabel.toUpperCase(), team.wins.toString()),
                    _buildGridStat(AppLocalizations.of(context)!.strkLabel.toUpperCase(), team.currentWinningStreak.toString()),
                  ],
                ),
                
                const SizedBox(height: VSPSpacing.md),
                
                // Footer: Branding
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/images/logo.png', height: 20, errorBuilder: (_, __, ___) => const SizedBox()),
                    const SizedBox(width: VSPSpacing.sm),
                    const Text(
                      'VSP CHAMPIONSHIP',
                      style: TextStyle(
                        color: VSPColors.white38,
                        fontSize: VspTypeSize.micro,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopStat(String label, String value, {bool isGold = false}) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: isGold ? VSPColors.warning : VSPColors.white38,
            fontSize: VspTypeSize.label,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: isGold ? VSPColors.warning : VSPColors.white,
            fontSize: VspTypeSize.pageTitle,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildGridStat(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: VSPColors.white38,
            fontSize: VspTypeSize.micro,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: VSPSpacing.xs),
        Text(
          value,
          style: const TextStyle(
            color: VSPColors.white,
            fontSize: VspTypeSize.section,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
