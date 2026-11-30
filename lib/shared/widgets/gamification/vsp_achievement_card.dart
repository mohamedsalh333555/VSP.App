import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../vsp_reward_reveal_overlay.dart';

/// Resolves original VSP artwork from a stable achievement identifier.
String resolveAchievementAsset({
  String? code,
  String? category,
  required bool isUnlocked,
}) {
  if (!isUnlocked) return VSPDSGamificationAssets.badgeLocked;
  final c = (code ?? '').trim().toLowerCase();
  final fallback = (category ?? '').trim().toLowerCase();

  // Specific shield identifiers must not all display the Immortal artwork.
  final shieldAsset = switch (c) {
    'silver' || 'shield_silver' => VSPDSGamificationAssets.shieldSilver,
    'gold' || 'shield_gold' => VSPDSGamificationAssets.shieldGold,
    'platinum' || 'shield_platinum' => VSPDSGamificationAssets.shieldPlatinum,
    'diamond' || 'shield_diamond' => VSPDSGamificationAssets.shieldDiamond,
    'elite' || 'shield_elite' => VSPDSGamificationAssets.shieldElite,
    'legendary' || 'shield_legendary' =>
      VSPDSGamificationAssets.shieldLegendary,
    'immortal' || 'shield_immortal' =>
      VSPDSGamificationAssets.shieldImmortal,
    _ => null,
  };
  if (shieldAsset != null) return shieldAsset;
  if (c.contains('explorer') ||
      c.contains('rival') ||
      c.contains('distinct') ||
      c.contains('opponent')) {
    return VSPDSGamificationAssets.badgeRival;
  }
  if (c.contains('streak') ||
      c.contains('unbeaten') ||
      c.contains('win') ||
      c.contains('victory')) {
    return VSPDSGamificationAssets.badgeStreak;
  }
  if (fallback == 'immortal') {
    return VSPDSGamificationAssets.shieldImmortal;
  }
  if (fallback == 'streak') {
    return VSPDSGamificationAssets.badgeStreak;
  }
  if (fallback == 'rival' || fallback == 'explorer') {
    return VSPDSGamificationAssets.badgeRival;
  }
  return VSPDSGamificationAssets.badgeChampion;
}

/// Spotlight showcase card for the featured unlocked achievement (Arena Prestige V3.2).
class VspAchievementSpotlight extends StatelessWidget {
  final String title;
  final String description;
  final String? assetPath;
  final Color accentColor;
  final bool isArabic;

  const VspAchievementSpotlight({
    super.key,
    required this.title,
    required this.description,
    required this.isArabic,
    this.assetPath,
    this.accentColor = VSPDSColors.tierImmortal,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedAsset = assetPath ?? VSPDSGamificationAssets.badgeChampion;
    return InkWell(
      onTap: () => VspRewardRevealOverlay.show(
        context,
        title: title,
        subtitle: description,
        badgeLabel: isArabic ? 'أبرز وسام مفتوح' : 'Featured Unlocked Trophy',
        assetPath: resolvedAsset,
        accentColor: accentColor,
        isArabic: isArabic,
      ),
      borderRadius: BorderRadius.circular(VSPDSRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(VSPDSSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(VSPDSRadius.lg),
          gradient: RadialGradient(
            center: const AlignmentDirectional(-0.7, 0.0),
            radius: 1.2,
            colors: [
              accentColor.withValues(alpha: 0.20),
              VSPDSGamification.arenaSurface,
            ],
          ),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          children: [
            Image.asset(
              resolvedAsset,
              width: 72,
              height: 72,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(width: VSPDSSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(VSPRadius.full),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      isArabic ? 'أبرز وسام مفتوح' : 'Featured Unlocked Trophy',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: VSPColors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: VSPDSGamification.arenaTextSecondary,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared metallic athletic achievement card (Arena Prestige V3.2).
/// Displays 3D sculpted badge assets, distinct Unlocked vs Locked contrast-verified states,
/// and opens a reveal modal on tap.
class VspAchievementCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final String? assetPath;
  final String? achievementCode;
  final Color accentColor;
  final bool isUnlocked;
  final String? progressText;
  final bool isArabic;
  final double? width;

  const VspAchievementCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.isUnlocked,
    required this.isArabic,
    this.assetPath,
    this.achievementCode,
    this.accentColor = VSPDSColors.tierImmortal,
    this.progressText,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedAsset = assetPath ??
        resolveAchievementAsset(
          code: achievementCode ?? title,
          isUnlocked: isUnlocked,
        );

    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: () => VspRewardRevealOverlay.show(
          context,
          title: title,
          subtitle: description.isNotEmpty
              ? description
              : (isUnlocked
                    ? (isArabic
                        ? 'تم توثيق هذا الوسام في سجل الفريق.'
                        : 'Verified milestone in team history.')
                    : (isArabic
                        ? 'تابع المنافسة لفتح هذا الإنجاز.'
                        : 'Keep competing to unlock this achievement.')),
          badgeLabel: isUnlocked
              ? (isArabic ? 'مفتوح ✓' : 'Unlocked ✓')
              : (progressText != null
                    ? (isArabic ? 'التقدم: $progressText' : 'Progress: $progressText')
                    : (isArabic ? 'مقفل' : 'Locked')),
          assetPath: resolvedAsset,
          icon: icon,
          accentColor: isUnlocked ? accentColor : VSPDSColors.blue500,
          isArabic: isArabic,
        ),
        borderRadius: BorderRadius.circular(VSPDSRadius.md),
        child: Container(
          width: width,
          padding: const EdgeInsets.fromLTRB(VSPDSSpacing.sm, VSPDSSpacing.sm, VSPDSSpacing.sm, VSPDSSpacing.sm),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isUnlocked
                  ? [
                      Color.alphaBlend(
                        accentColor.withValues(alpha: 0.14),
                        VSPDSGamification.arenaElevated,
                      ),
                      VSPDSGamification.arenaDark,
                    ]
                  : [
                      VSPDSGamification.arenaPanel,
                      VSPDSGamification.arenaDark,
                    ],
            ),
            borderRadius: BorderRadius.circular(VSPDSRadius.md),
            border: Border.all(
              color: isUnlocked
                  ? accentColor.withValues(alpha: 0.34)
                  : VSPDSColors.white10,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? accentColor.withValues(alpha: 0.14)
                        : VSPDSColors.white08,
                    borderRadius: BorderRadius.circular(VSPRadius.full),
                    border: Border.all(
                      color: isUnlocked
                          ? accentColor.withValues(alpha: 0.36)
                          : VSPDSColors.white12,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isUnlocked ? Iconsax.tick_circle_copy : Iconsax.lock_1_copy,
                        size: 10,
                        color: isUnlocked
                            ? accentColor
                            : VSPDSGamification.arenaTextSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isUnlocked
                            ? (isArabic ? 'مفتوح' : 'Unlocked')
                            : (progressText ?? (isArabic ? 'مقفل' : 'Locked')),
                        style: TextStyle(
                          color: isUnlocked
                              ? accentColor
                              : VSPDSGamification.arenaTextSecondary,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Opacity(
                opacity: isUnlocked ? 1.0 : 0.85,
                child: Image.asset(
                  resolvedAsset,
                  width: 60,
                  height: 60,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => Icon(
                    icon,
                    size: 38,
                    color: isUnlocked
                        ? accentColor
                        : VSPDSGamification.arenaTextSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: VSPColors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: VSPDSGamification.arenaTextSecondary,
                    fontSize: 10,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
