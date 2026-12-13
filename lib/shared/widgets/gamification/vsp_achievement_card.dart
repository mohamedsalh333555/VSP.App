import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../vsp_reward_reveal_overlay.dart';
import '../../../data/models/team_gamification_models.dart';
import '../shields/vsp_shield_badge.dart';

TeamShieldTier? achievementShieldTier(String? code, [String? category]) {
  final c = (code ?? '').trim().toLowerCase().replaceFirst(RegExp(r'^shield_'), '');
  final tier = TeamShieldTier.fromCode(c);
  if (tier != TeamShieldTier.none) return tier;
  return category == 'immortal' ? TeamShieldTier.immortal : null;
}

/// Resolves original VSP artwork from a stable achievement identifier.
String resolveAchievementAsset({
  String? code,
  String? category,
  required bool isUnlocked,
}) {
  if (!isUnlocked) return VSPDSGamificationAssets.badgeLocked;
  final c = (code ?? '').trim().toLowerCase();
  final fallback = (category ?? '').trim().toLowerCase();

  final shieldTier = achievementShieldTier(c, fallback);
  if (shieldTier != null) return shieldTier.assetPath!;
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
    final shield = TeamShieldTier.values.where((t) => t.assetPath == resolvedAsset).firstOrNull;
    return InkWell(
      onTap: () => VspRewardRevealOverlay.show(
        context,
        title: title,
        subtitle: description,
        badgeLabel: isArabic ? 'أبرز وسام مفتوح' : 'Featured Unlocked Trophy',
        shieldTier: shield,
        assetPath: shield == null ? resolvedAsset : null,
        accentColor: accentColor,
        isArabic: isArabic,
      ),
      borderRadius: BorderRadius.circular(VSPDSRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(VSPDSSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(VSPDSRadius.lg),
          color: VSPDSGamification.arenaSurface,
          border: Border.all(color: VSPColors.divider),
        ),
        child: Row(
          children: [
            if (shield != null)
              VspShieldBadge(tier: shield, size: 72, isArabic: isArabic, displayState: VspShieldState.historical)
            else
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
                  Text(
                    isArabic ? 'أبرز إنجاز' : 'Featured achievement',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: VSPColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: VSPDSSpacing.xxs),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: VSPColors.white,
                      fontSize: VspTypeSize.subtitle,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: VspSpace.hairline),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: VSPDSGamification.arenaTextSecondary,
                        fontSize: VspTypeSize.caption,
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
    final shield = TeamShieldTier.values.where((t) => t.assetPath == resolvedAsset).firstOrNull ??
        achievementShieldTier(achievementCode ?? title);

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
          shieldTier: shield,
          assetPath: shield == null ? resolvedAsset : null,
          icon: icon,
          accentColor: isUnlocked ? accentColor : VSPDSColors.blue500,
          isArabic: isArabic,
        ),
        borderRadius: BorderRadius.circular(VSPDSRadius.md),
        child: Container(
          width: width,
          padding: const EdgeInsets.fromLTRB(VSPDSSpacing.sm, VSPDSSpacing.sm, VSPDSSpacing.sm, VSPDSSpacing.sm),
          decoration: BoxDecoration(
            color: VSPDSGamification.arenaSurface,
            borderRadius: BorderRadius.circular(VSPDSRadius.md),
            border: Border.all(color: VSPColors.divider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isUnlocked ? Iconsax.tick_circle_copy : Iconsax.lock_1_copy,
                      size: VSPDSizes.statusIcon,
                      color: isUnlocked ? VSPColors.info : VSPColors.textSecondary,
                    ),
                    const SizedBox(width: VSPDSSpacing.xxs),
                    Flexible(
                      child: Text(
                        isUnlocked
                            ? (isArabic ? 'مفتوح' : 'Unlocked')
                            : (progressText ?? (isArabic ? 'مقفل' : 'Locked')),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: VSPColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: VSPDSSpacing.xs),
              if (shield != null)
                VspShieldBadge(
                  tier: shield,
                  size: 60,
                  isArabic: isArabic,
                  displayState: isUnlocked ? VspShieldState.historical : VspShieldState.locked,
                )
              else Opacity(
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: VSPColors.white,
                  fontSize: VspTypeSize.bodySmall,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
