import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../vsp_reward_reveal_overlay.dart';

/// Shared metallic athletic achievement card used across My Team, Verified Achievements, and Public Team Profile.
/// Renders distinct Unlocked vs Locked states, optional progress telemetry, and opens a skippable reveal modal on tap.
class VspAchievementCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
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
    this.accentColor = VSPDSGamification.podiumGold,
    this.progressText,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = isUnlocked ? accentColor : VSPColors.textMuted;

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
                    ? (isArabic ? 'تم توثيق هذا الوسام في سجل الفريق.' : 'Verified milestone in team history.')
                    : (isArabic ? 'تابع المنافسة لفتح هذا الإنجاز.' : 'Keep competing to unlock this achievement.')),
          badgeLabel: isUnlocked
              ? (isArabic ? 'إنجاز موثق ✓' : 'Verified ✓')
              : (progressText != null
                    ? (isArabic ? 'قيد التقدم: $progressText' : 'Progress: $progressText')
                    : (isArabic ? 'مقفل' : 'Locked')),
          icon: icon,
          accentColor: isUnlocked ? accentColor : VSPDSColors.blue500,
          isArabic: isArabic,
        ),
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        child: Container(
          width: width,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: isUnlocked
                ? VSPDSGamification.shieldSurfaceGradient(accentColor)
                : VSPDSGamification.arenaCardGradient,
            borderRadius: BorderRadius.circular(VSPRadius.lg),
            border: Border.all(
              color: isUnlocked
                  ? accentColor.withValues(alpha: 0.48)
                  : VSPDSColors.white08,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isUnlocked
                          ? accentColor.withValues(alpha: 0.16)
                          : VSPDSGamification.arenaElevated,
                      border: Border.all(
                        color: effectiveAccent.withValues(
                          alpha: isUnlocked ? 0.55 : 0.25,
                        ),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: 18,
                      color: effectiveAccent,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: isUnlocked
                          ? VSPDSColors.blue500.withValues(alpha: 0.16)
                          : VSPDSGamification.arenaElevated,
                      borderRadius: BorderRadius.circular(VSPRadius.full),
                      border: Border.all(
                        color: isUnlocked
                            ? VSPDSColors.blue500.withValues(alpha: 0.45)
                            : VSPDSColors.white12,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isUnlocked ? Iconsax.tick_circle_copy : Iconsax.lock_1_copy,
                          size: 11,
                          color: isUnlocked ? VSPDSColors.blue500 : VSPColors.textSecondary,
                        ),
                        if (progressText != null && !isUnlocked) ...[
                          const SizedBox(width: 4),
                          Text(
                            progressText!,
                            style: VSPTypography.numericStyle.copyWith(
                              color: VSPColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isUnlocked ? VSPColors.white : VSPColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: VSPColors.textSecondary,
                    fontSize: 10.5,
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
