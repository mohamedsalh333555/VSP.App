import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';

class TeamProfileAchievementsSection extends StatelessWidget {
  final Team team;

  const TeamProfileAchievementsSection({super.key, required this.team});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final badges = [
      (
        id: 'explorer',
        name: isArabic ? 'مواجهة 5 فرق' : '5 Teams Played',
        description: isArabic
            ? 'العب ضد 5 فرق مختلفة'
            : 'Play against 5 different teams',
        icon: Iconsax.discover_copy,
      ),
      (
        id: 'gladiator',
        name: isArabic ? 'محارب الملاعب' : 'Gladiator',
        description: isArabic
            ? 'العب 10 مباريات رسمية'
            : 'Play 10 official matches',
        icon: Iconsax.security_safe_copy,
      ),
      (
        id: 'streak_3',
        name: isArabic ? 'سلسلة 3 انتصارات' : '3-Win Streak',
        description: isArabic
            ? 'حقق 3 انتصارات متتالية'
            : 'Win 3 matches in a row',
        icon: Iconsax.flash_1_copy,
      ),
    ];

    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: VSPSpacing.lg,
          runSpacing: VSPSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.teamAchievements, style: textTheme.titleLarge),
            if (team.currentWinningStreak > 0)
              Text(
                l10n.winStreak(team.currentWinningStreak),
                style: textTheme.labelMedium?.copyWith(
                  color: VSPColors.textSecondary,
                ),
              ),
          ],
        ),
        const SizedBox(height: VSPSpacing.md),
        Wrap(
          spacing: VSPSpacing.md,
          runSpacing: VSPSpacing.md,
          children: [
            for (final badge in badges)
              _AchievementTile(
                key: ValueKey(badge.id),
                icon: badge.icon,
                name: badge.name,
                description: badge.description,
                unlocked: team.unlockedBadges.contains(badge.id),
                lockedLabel: isArabic ? 'مغلق' : 'Locked',
              ),
          ],
        ),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final IconData icon;
  final String name;
  final String description;
  final bool unlocked;
  final String lockedLabel;

  const _AchievementTile({
    super.key,
    required this.icon,
    required this.name,
    required this.description,
    required this.unlocked,
    required this.lockedLabel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final status = unlocked ? l10n.completed : lockedLabel;
    final radius = BorderRadius.circular(VSPRadius.card);
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: VSPColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: VSPColors.divider),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: VSPColors.surface,
            title: Text(name),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(description),
                const SizedBox(height: VSPSpacing.md),
                Text(status),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.close),
              ),
            ],
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 144, minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.all(VSPSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  unlocked ? icon : Iconsax.lock_1_copy,
                  color: VSPColors.textSecondary,
                ),
                const SizedBox(height: VSPSpacing.sm),
                Text(name, textAlign: TextAlign.center, style: textTheme.labelLarge),
                Text(
                  status,
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    color: VSPColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
