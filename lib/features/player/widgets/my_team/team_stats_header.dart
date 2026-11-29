import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';

/// Header section displaying athletic team ranking & performance metrics (Points, Members, Trophies, Wins).
class TeamStatsHeader extends StatelessWidget {
  final Team team;
  final int membersCount;
  final bool isArabic;

  const TeamStatsHeader({
    super.key,
    required this.team,
    required this.membersCount,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: isArabic ? 'تفاصيل نقاط الترتيب' : 'Ranking points details',
            child: InkWell(
              onTap: () => _showRankingInfoDialog(context),
              borderRadius: BorderRadius.circular(VSPRadius.md),
              child: _buildStatCard(
                context,
                team.points.toString(),
                isArabic ? 'نقاط الترتيب' : l10n.points,
                accentColor: VSPDSGamification.podiumGold,
                showInfoIcon: true,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            context,
            membersCount.toString(),
            l10n.members,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            context,
            team.championshipsWon.toString(),
            l10n.trophies,
            accentColor: VSPDSGamification.podiumGoldLight,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            context,
            team.wins.toString(),
            l10n.wins,
            accentColor: VSPDSColors.blue500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String value,
    String label, {
    Color? accentColor,
    bool showInfoIcon = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(VSPRadius.md),
        gradient: VSPDSGamification.arenaCardGradient,
        border: Border.all(
          color: accentColor != null
              ? accentColor.withValues(alpha: 0.28)
              : VSPDSColors.white12,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: VSPTypography.numericStyle.copyWith(
                    color: accentColor ?? VSPColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: VSPColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (showInfoIcon)
            PositionedDirectional(
              top: -4,
              end: 0,
              child: Icon(
                Iconsax.info_circle_copy,
                size: 13,
                color: VSPDSGamification.podiumGold.withValues(alpha: 0.9),
              ),
            ),
        ],
      ),
    );
  }

  void _showRankingInfoDialog(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VSPColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VSPRadius.xl),
          side: const BorderSide(color: VSPColors.white12),
        ),
        title: Row(
          children: [
            const Icon(
              Iconsax.ranking_1_copy,
              color: VSPDSGamification.podiumGold,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isAr ? 'نقاط الترتيب الشهري (3 / 1 / 0)' : 'Monthly Ranking Points (3 / 1 / 0)',
                style: const TextStyle(
                  color: VSPColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          isAr
              ? 'تُحسب نقاط الترتيب التنافسي في المحافظة بنظام 3 نقاط للفوز ونقطة واحدة للتعادل، وهي مستقلة تماماً عن نقاط خبرة الموسم (XP) الخاصة بالدرع السنوي.'
              : 'Competitive monthly points follow standard football scoring (Win 3 / Draw 1 / Loss 0) per governorate, and stay completely independent from seasonal Shield XP.',
          style: const TextStyle(
            color: VSPColors.textSecondary,
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              isAr ? 'حسناً' : 'OK',
              style: const TextStyle(
                color: VSPColors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
