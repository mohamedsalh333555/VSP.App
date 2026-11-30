import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../shared/widgets/gamification/vsp_achievement_card.dart';

/// Section showcasing the team's milestone streak & explorer achievements.
class TeamAchievementsSection extends StatelessWidget {
  final Team team;
  final bool isArabic;

  const TeamAchievementsSection({
    super.key,
    required this.team,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final int uniqueOpponentsCount = team.playedOpponents.isNotEmpty
        ? team.playedOpponents.length
        : (team.wins + team.draws + team.losses);

    final badges = [
      (
        code: 'streak_3',
        title: isArabic ? 'سلسلة 3 انتصارات' : '3-Win Streak',
        icon: Iconsax.flash_1_copy,
        desc: isArabic
            ? 'تحقيق الفوز في 3 مباريات متتالية بدون هزيمة'
            : 'Win 3 matches in a row without defeat',
        isUnlocked: team.currentWinningStreak >= 3,
        progress: '${team.currentWinningStreak.clamp(0, 3)}/3',
        color: VSPDSGamification.podiumGold,
      ),
      (
        code: 'streak_10',
        title: isArabic ? 'سلسلة 10 انتصارات' : '10-Win Streak',
        icon: Iconsax.security_safe_copy,
        desc: isArabic
            ? 'تحقيق الفوز في 10 مباريات متتالية بدون هزيمة'
            : 'Win 10 matches in a row without defeat',
        isUnlocked: team.currentWinningStreak >= 10,
        progress: '${team.currentWinningStreak.clamp(0, 10)}/10',
        color: VSPDSColors.tierElite,
      ),
      (
        code: 'explorer_5',
        title: isArabic ? 'مواجهة 5 فرق مختلفة' : '5 Unique Opponents',
        icon: Iconsax.discover_copy,
        desc: isArabic
            ? 'خوض مباريات رسمية ضد 5 فرق مختلفة'
            : 'Play official challenges against 5 different teams',
        isUnlocked: uniqueOpponentsCount >= 5,
        progress: '${uniqueOpponentsCount.clamp(0, 5)}/5',
        color: VSPDSColors.tierDiamond,
      ),
      (
        code: 'tournament_champion',
        title: isArabic ? 'بطل البطولات' : 'Tournament Champion',
        icon: Iconsax.cup_copy,
        desc: isArabic
            ? 'التتويج بلقب أي بطولة رسمية مع فريقك'
            : 'Win at least 1 official VSP tournament',
        isUnlocked: team.championshipsWon >= 1,
        progress: '${team.championshipsWon.clamp(0, 1)}/1',
        color: VSPDSGamification.podiumGold,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isArabic ? 'إنجازات الفريق' : 'Team Achievements',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: VSPSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final singleColumn = constraints.maxWidth < 250 ||
                MediaQuery.textScalerOf(context).scale(13) > 19;
            final cardWidth = singleColumn
                ? constraints.maxWidth
                : (constraints.maxWidth - VSPDSSpacing.sm) / 2;
            return Wrap(
              spacing: VSPDSSpacing.sm,
              runSpacing: VSPDSSpacing.sm,
              children: badges.map((b) {
                return VspAchievementCard(
                  width: cardWidth,
                  title: b.title,
                  description: b.desc,
                  icon: b.icon,
                  achievementCode: b.code,
                  accentColor: b.color,
                  isUnlocked: b.isUnlocked,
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
