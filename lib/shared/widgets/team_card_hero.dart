import 'package:flutter/material.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../core/ui/tokens/vsp_design_tokens.dart';
import '../../core/ui/tokens/vsp_tokens.dart';
import '../../data/models.dart';
import '../../data/models/team_gamification_models.dart';
import 'shields/vsp_shield_badge.dart';
import 'vsp_reward_reveal_overlay.dart';

/// Arena Prestige V3.2 Hero Team Identity Card displayed in Profile & Share preview.
/// Features stadium tunnel backdrop, chamfered sports frame, floating 3D shield
/// overflowing the top edge, tonal telemetry strip, and 6-tier shield ladder.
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
    final xpFormatted = _formatNumber(seasonXp);
    final tierColor = shieldTier.primaryColor;
    final isNarrow = MediaQuery.sizeOf(context).width < 350;
    final shieldSize = isNarrow ? 98.0 : 112.0;

    return Padding(
      padding: EdgeInsets.only(top: shieldSize * 0.30),
      child: SizedBox(
        width: isScreenshotMode ? 350 : double.infinity,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Main chamfered hero container
            ClipPath(
              clipper: const VspChamferClipper(
                topEndCut: 18,
                bottomStartCut: 18,
              ),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: VSPDSGamification.arenaSurface,
                  border: Border.all(
                    color: shieldTier == TeamShieldTier.none
                        ? VSPDSColors.white15
                        : tierColor.withValues(alpha: 0.36),
                    width: 1.0,
                  ),
                ),
                child: Stack(
                  children: [
                    // Stadium tunnel backdrop
                    Positioned.fill(
                      child: Opacity(
                        opacity: shieldTier == TeamShieldTier.none ? 0.16 : 0.30,
                        child: Image.asset(
                          VSPDSGamificationAssets.campaignArenaHero,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, __, ___) => const SizedBox(),
                        ),
                      ),
                    ),
                    // Directional dark scrim
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              VSPDSGamification.arenaDeep.withValues(alpha: 0.30),
                              VSPDSGamification.arenaDeep.withValues(alpha: 0.92),
                              VSPDSGamification.arenaDark,
                            ],
                            stops: const [0.0, 0.65, 1.0],
                          ),
                        ),
                      ),
                    ),
                    // Foreground content
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        isNarrow ? 10 : 14,
                        12,
                        isNarrow ? 10 : 14,
                        14,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Top bar: Season badge & Titles pill
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: tierColor.withValues(alpha: 0.12),
                                  border: BorderDirectional(
                                    start: BorderSide(
                                      color: tierColor,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'VSP // S01',
                                  style: VSPTypography.numericStyle.copyWith(
                                    color: tierColor,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: tierColor.withValues(alpha: 0.10),
                                  borderRadius:
                                      BorderRadius.circular(VSPRadius.full),
                                  border: Border.all(
                                    color: tierColor.withValues(alpha: 0.30),
                                  ),
                                ),
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    '${l10n.gldLabel}: ${team.championshipsWon}',
                                    style: VSPTypography.numericStyle.copyWith(
                                      color: tierColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: shieldSize * 0.44),

                          // Team Name
                          Text(
                            team.name,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isNarrow ? 16 : 18.5,
                              fontWeight: FontWeight.w900,
                              color: VSPColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),

                          // Shield Tier Name
                          Text(
                            shieldTier.label(isArabic),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: tierColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),

                          // Big XP Counter (LTR isolated)
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  xpFormatted,
                                  style: VSPTypography.numericStyle.copyWith(
                                    color: VSPColors.white,
                                    fontSize: isNarrow ? 22 : 25,
                                    fontWeight: FontWeight.w900,
                                    height: 1.0,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'XP',
                                  style: VSPTypography.numericStyle.copyWith(
                                    color: tierColor,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 10),

                          // 4-cell borderless tonal telemetry strip
                          Container(
                            decoration: BoxDecoration(
                              color: VSPDSGamification.arenaDark.withValues(alpha: 0.74),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              children: [
                                _TelemetryCell(
                                  value: winRate,
                                  label: l10n.winRateLabel,
                                  isNarrow: isNarrow,
                                ),
                                _TelemetryDivider(),
                                _TelemetryCell(
                                  value: team.wins.toString(),
                                  label: l10n.winsLabel,
                                  isNarrow: isNarrow,
                                ),
                                _TelemetryDivider(),
                                _TelemetryCell(
                                  value: team.currentWinningStreak.toString(),
                                  label: l10n.strkLabel,
                                  valueColor: tierColor,
                                  isNarrow: isNarrow,
                                ),
                                _TelemetryDivider(),
                                _TelemetryCell(
                                  value: team.championshipsWon.toString(),
                                  label: l10n.gldLabel,
                                  isNarrow: isNarrow,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 9),

                          // 6-node tier ladder
                          _TierLadderRow(
                            currentTier: shieldTier,
                            isArabic: isArabic,
                            isNarrow: isNarrow,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Floating 3D Shield Crest overflowing top edge
            Positioned(
              top: -(shieldSize * 0.30),
              child: GestureDetector(
                onTap: () {
                  if (shieldTier == TeamShieldTier.none) return;
                  VspRewardRevealOverlay.show(
                    context,
                    title: shieldTier.label(isArabic),
                    subtitle: isArabic
                        ? '$xpFormatted XP • الدرع السنوي الرسمي'
                        : '$xpFormatted XP • Official Annual Shield',
                    badgeLabel: isArabic ? 'درع الفريق' : 'Team Shield',
                    shieldTier: shieldTier,
                    accentColor: tierColor,
                    isArabic: isArabic,
                  );
                },
                child: VspShieldBadge(
                  tier: shieldTier,
                  size: shieldSize,
                  showGlow: true,
                  isArabic: isArabic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatNumber(double val) {
    final intVal = val.round();
    final str = intVal.toString();
    return str.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }
}

class _TelemetryCell extends StatelessWidget {
  final String value;
  final String label;
  final Color? valueColor;
  final bool isNarrow;

  const _TelemetryCell({
    required this.value,
    required this.label,
    this.valueColor,
    this.isNarrow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: VSPTypography.numericStyle.copyWith(
                color: valueColor ?? VSPColors.white,
                fontSize: isNarrow ? 13 : 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: VSPDSGamification.arenaTextSecondary,
              fontSize: isNarrow ? 8.5 : 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TelemetryDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      color: Colors.white.withValues(alpha: 0.06),
    );
  }
}

class _TierLadderRow extends StatelessWidget {
  final TeamShieldTier currentTier;
  final bool isArabic;
  final bool isNarrow;

  const _TierLadderRow({
    required this.currentTier,
    required this.isArabic,
    required this.isNarrow,
  });

  static const _tiers = [
    TeamShieldTier.silver,
    TeamShieldTier.gold,
    TeamShieldTier.diamond,
    TeamShieldTier.elite,
    TeamShieldTier.legendary,
    TeamShieldTier.immortal,
  ];

  String _shortTierLabel(TeamShieldTier t, bool isAr) {
    if (!isAr) return t.label(false);
    return switch (t) {
      TeamShieldTier.silver => 'الفضي',
      TeamShieldTier.gold => 'الذهبي',
      TeamShieldTier.diamond => 'الماسي',
      TeamShieldTier.elite => 'النخبة',
      TeamShieldTier.legendary => 'الأسطوري',
      TeamShieldTier.immortal => 'الخالد',
      TeamShieldTier.none => 'بدون درع',
    };
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _tiers.indexOf(currentTier);
    return Row(
      children: List.generate(_tiers.length, (i) {
        final t = _tiers[i];
        final isCur = t == currentTier;
        final isDone = currentIndex >= 0 && i <= currentIndex;
        final asset = t.assetPath;
        return Expanded(
          child: Container(
            margin: EdgeInsetsDirectional.only(end: i == _tiers.length - 1 ? 0 : 4),
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            decoration: BoxDecoration(
              color: isCur
                  ? t.primaryColor.withValues(alpha: 0.12)
                  : VSPDSGamification.arenaPanel.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(VSPDSRadius.sm),
              border: Border.all(
                color: isCur ? t.primaryColor : Colors.transparent,
              ),
            ),
            child: Opacity(
              opacity: isCur ? 1.0 : (isDone ? 0.86 : 0.48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (asset != null)
                    Image.asset(
                      asset,
                      width: isNarrow ? 20 : 24,
                      height: isNarrow ? 20 : 24,
                      fit: BoxFit.contain,
                    ),
                  const SizedBox(height: 3),
                  Text(
                    _shortTierLabel(t, isArabic),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: VSPColors.textPrimary,
                      fontSize: isNarrow ? 7.0 : 8.0,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
