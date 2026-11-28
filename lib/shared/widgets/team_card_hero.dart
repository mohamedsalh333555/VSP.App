import 'package:flutter/material.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../core/ui/tokens/vsp_design_tokens.dart';
import '../../core/ui/tokens/vsp_tokens.dart';
import '../../data/models.dart';
import '../../data/models/team_gamification_models.dart';
import 'shields/vsp_shield_badge.dart';
import 'vsp_team_monogram.dart';

/// Premium Dark Athletic Team Identity Card displayed in Profile & Share preview.
/// Uses live [gamificationProfile] metrics when supplied so Season XP and 3D Shield stay authoritative.
class TeamCardHero extends StatelessWidget {
  final Team team;
  final TeamGamificationProfile? gamificationProfile;
  final bool isScreenshotMode;

  const TeamCardHero({
    super.key,
    required this.team,
    this.gamificationProfile,
    this.isScreenshotMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final l10n = AppLocalizations.of(context)!;
    final shieldTier = gamificationProfile?.currentShield ??
        TeamShieldTier.fromCode(team.currentShield);
    final seasonXp = gamificationProfile?.seasonXp ?? team.currentSeasonXp;
    final winRate = team.matchesPlayed > 0
        ? '${(team.wins / team.matchesPlayed * 100).toStringAsFixed(0)}%'
        : '0%';
    final xpFormatted = seasonXp % 1 == 0
        ? seasonXp.toInt().toString()
        : seasonXp.toStringAsFixed(1);
    final tierColor = shieldTier.primaryColor;

    return Container(
      width: isScreenshotMode ? 350 : double.infinity,
      constraints: const BoxConstraints(minHeight: 410, maxHeight: 470),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        gradient: VSPDSGamification.shieldSurfaceGradient(tierColor),
        boxShadow: const [VSPDSElevation.strong],
        border: Border.all(
          color: shieldTier == TeamShieldTier.none
              ? VSPDSColors.white12
              : tierColor.withValues(alpha: 0.45),
          width: 1.4,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -50,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      tierColor.withValues(
                        alpha: shieldTier == TeamShieldTier.none ? 0.05 : 0.16,
                      ),
                      Colors.transparent,
                    ],
                    radius: 0.9,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(VSPSpacing.lg),
            child: Column(
              children: [
                // 1. Top Telemetry: Season XP, Team Monogram & Championships
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTopStat(
                      isArabic ? 'خبرة الموسم' : 'SEASON XP',
                      xpFormatted,
                    ),
                    VspTeamMonogram(
                      teamName: team.name,
                      logoUrl: team.logoUrl,
                      size: 46,
                      accentColor: tierColor,
                    ),
                    _buildTopStat(
                      l10n.gldLabel,
                      team.championshipsWon.toString(),
                      accent: VSPDSGamification.podiumGold,
                    ),
                  ],
                ),

                const SizedBox(height: VSPSpacing.md),

                // 2. Sculpted 3D Metallic Shield Focal Crest
                VspShieldBadge(
                  tier: shieldTier,
                  size: 112,
                  showGlow: true,
                  isArabic: isArabic,
                ),

                const SizedBox(height: VSPSpacing.md),

                // 3. Team Name
                Text(
                  team.name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: VSPColors.textPrimary,
                    letterSpacing: isArabic ? 0.0 : 1.0,
                  ),
                ),

                const SizedBox(height: 8),

                // 4. Annual Shield Pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(VSPRadius.full),
                    border: Border.all(
                      color: tierColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    shieldTier.label(isArabic),
                    style: TextStyle(
                      color: tierColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: isArabic ? 0.0 : 0.8,
                    ),
                  ),
                ),

                const Spacer(),
                const Divider(color: VSPColors.white12, thickness: 1),
                const SizedBox(height: 4),

                // 5. Athletic Stats Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildGridStat(l10n.winRateLabel, winRate),
                    _buildGridStat(
                      isArabic ? l10n.winsLabel : l10n.winsLabel.toUpperCase(),
                      team.wins.toString(),
                    ),
                    _buildGridStat(
                      isArabic ? l10n.strkLabel : l10n.strkLabel.toUpperCase(),
                      team.currentWinningStreak.toString(),
                    ),
                  ],
                ),

                const SizedBox(height: VSPSpacing.sm),

                // Footer: Branding
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      height: 18,
                      errorBuilder: (_, __, ___) => const SizedBox(),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'VSP COMPETITIVE SERIES',
                      style: TextStyle(
                        color: VSPColors.white38,
                        fontSize: 10,
                        letterSpacing: 2.2,
                        fontWeight: FontWeight.w500,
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

  Widget _buildTopStat(String label, String value, {Color? accent}) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: accent ?? VSPColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: VSPTypography.numericStyle.copyWith(
            color: accent ?? VSPColors.white,
            fontSize: 22,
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
            color: VSPColors.textSecondary,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: VSPTypography.numericStyle.copyWith(
            color: VSPColors.white,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
