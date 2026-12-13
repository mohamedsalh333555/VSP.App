import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/gamification/vsp_achievement_card.dart';

/// Public fallback achievements showcase when gamification RPC is absent.
class TeamProfileAchievementsSection extends StatelessWidget {
  final Team team;

  const TeamProfileAchievementsSection({
    super.key,
    required this.team,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final int uniqueOpponentsCount = team.playedOpponents.isNotEmpty
        ? team.playedOpponents.length
        : (team.wins + team.draws + team.losses);

    final badges = [
      (
        id: 'explorer',
        name: isArabic ? 'مواجهة 5 فرق' : '5 Teams Played',
        icon: Iconsax.discover_copy,
        desc: isArabic
            ? 'اللعب ضد 5 فرق مختلفة'
            : 'Play against 5 different teams',
        unlocked: team.unlockedBadges.contains('explorer') || uniqueOpponentsCount >= 5,
        progress: '${uniqueOpponentsCount.clamp(0, 5)}/5',
        color: VSPDSColors.tierDiamond,
      ),
      (
        id: 'gladiator',
        name: isArabic ? 'محارب الملاعب' : 'Gladiator (10+)',
        icon: Iconsax.security_safe_copy,
        desc: isArabic
            ? 'خوض 10 مباريات رسمية أو أكثر'
            : 'Played 10+ official matches',
        unlocked: team.unlockedBadges.contains('gladiator') || team.matchesPlayed >= 10,
        progress: '${team.matchesPlayed.clamp(0, 10)}/10',
        color: VSPDSColors.tierElite,
      ),
      (
        id: 'streak_3',
        name: isArabic ? 'سلسلة 3 انتصارات' : '3-Win Streak',
        icon: Iconsax.flash_1_copy,
        desc: isArabic
            ? 'الفوز في 3 مباريات متتالية'
            : 'Won 3 matches in a row',
        unlocked: team.unlockedBadges.contains('streak_3') || team.currentWinningStreak >= 3,
        progress: '${team.currentWinningStreak.clamp(0, 3)}/3',
        color: VSPDSGamification.podiumGold,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.teamAchievements,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            if (team.currentWinningStreak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: VSPDSGamification.podiumGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(VSPDSRadius.full),
                  border: Border.all(
                    color: VSPDSGamification.podiumGold.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Iconsax.flash_1_copy,
                      color: VSPDSGamification.podiumGold,
                      size: 14,
                    ),
                    const SizedBox(width: VSPSpacing.xs),
                    Text(
                      l10n.winStreak(team.currentWinningStreak),
                      style: const TextStyle(
                        color: VSPDSGamification.podiumGold,
                        fontSize: VspTypeSize.caption,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: VSPSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: badges.map((b) {
                return VspAchievementCard(
                  width: cardWidth,
                  title: b.name,
                  description: b.desc,
                  icon: b.icon,
                  achievementCode: b.id,
                  accentColor: b.color,
                  isUnlocked: b.unlocked,
                  progressText: b.progress,
                  isArabic: isArabic,
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
