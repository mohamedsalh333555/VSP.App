import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/ui/tokens/vsp_tokens.dart';
import '../../core/ui/tokens/vsp_type_size.dart';
import '../../data/models.dart';
import '../../data/models/team_gamification_models.dart';
import 'shields/vsp_shield_badge.dart';

/// Displays the complete Season Progress, Shields, Immortal Reward Size Submission,
/// Monthly Free-Hour Awards, Progressive Missions, Unified Achievements,
/// Strongest Team Skill Results, and Season History for a team.
///
/// When [isPrivateView] is false (public [TeamProfileScreen]), private operational
/// details such as monthly mission targets, player jersey sizes, and delivery
/// controls are strictly hidden.
class TeamGamificationPanel extends StatefulWidget {
  final TeamGamificationProfile profile;
  final Team team;
  final bool isPrivateView;
  final String? currentUserId;
  final Future<bool> Function(
    String entitlementId,
    String targetUserId,
    String size,
  )? onSubmitImmortalSize;
  final VoidCallback? onRedeemFreeHour;

  const TeamGamificationPanel({
    super.key,
    required this.profile,
    required this.team,
    required this.isPrivateView,
    this.currentUserId,
    this.onSubmitImmortalSize,
    this.onRedeemFreeHour,
  });

  @override
  State<TeamGamificationPanel> createState() => _TeamGamificationPanelState();
}

class _TeamGamificationPanelState extends State<TeamGamificationPanel> {
  final Set<String> _savingSizeUsers = {};

  static const _jerseySizes = ['S', 'M', 'L', 'XL', 'XXL', '3XL'];

  String _fmtNum(num v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final p = widget.profile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSeasonAndShieldCard(context, p, isArabic),
        const SizedBox(height: VSPSpacing.md),
        if (widget.isPrivateView &&
            (p.immortalReward != null ||
                p.currentShield == TeamShieldTier.immortal)) ...[
          _buildImmortalRewardCard(context, p, isArabic),
          const SizedBox(height: VSPSpacing.md),
        ],
        if (widget.isPrivateView && p.freeHourAwards.isNotEmpty) ...[
          _buildFreeHourAwardsCard(context, p, isArabic),
          const SizedBox(height: VSPSpacing.md),
        ],
        if (widget.isPrivateView && p.missions != null) ...[
          _buildMonthlyMissionsCard(context, p.missions!, isArabic),
          const SizedBox(height: VSPSpacing.md),
        ],
        if (p.achievements.isNotEmpty) ...[
          _buildUnifiedAchievementsCard(context, p.achievements, isArabic),
          const SizedBox(height: VSPSpacing.md),
        ],
        if (p.strongestTeamResults.isNotEmpty) ...[
          _buildStrongestTeamResultsCard(context, p.strongestTeamResults, isArabic),
          const SizedBox(height: VSPSpacing.md),
        ],
        if (p.seasonHistory.isNotEmpty) ...[
          _buildSeasonHistoryCard(context, p.seasonHistory, isArabic),
        ],
      ],
    );
  }

  Widget _buildSeasonAndShieldCard(
    BuildContext context,
    TeamGamificationProfile p,
    bool isArabic,
  ) {
    final nextTier = p.currentShield.nextTier;
    final currentReq = p.currentShield.requiredXp;
    final nextReq = nextTier?.requiredXp ?? p.currentShield.requiredXp;
    final xpProgress = nextTier == null
        ? 1.0
        : ((p.seasonXp - currentReq) / (nextReq - currentReq).clamp(1, 999999))
            .clamp(0.0, 1.0);
    final remainingXp = nextTier == null
        ? 0.0
        : (nextTier.requiredXp - p.seasonXp).clamp(0.0, 999999.0);

    final immortalChallengePct = (p.weightedChallenges / 60.0).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(
          color: p.currentShield.primaryColor.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VspShieldBadge(
                tier: p.currentShield,
                size: 62,
                showGlow: true,
              ),
              const SizedBox(width: VspSpace.inset),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isArabic ? p.seasonNameAr : p.seasonNameEn,
                          style: const TextStyle(
                            color: VSPColors.textSecondary,
                            fontSize: VspTypeSize.caption,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!p.isOfficialLive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: VSPColors.warning.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isArabic ? 'قبل الإطلاق' : 'Pre-launch',
                              style: const TextStyle(
                                color: VSPColors.warning,
                                fontSize: VspTypeSize.micro,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: VSPSpacing.xs),
                    Text(
                      p.currentShield.label(isArabic),
                      style: TextStyle(
                        color: p.currentShield.primaryColor,
                        fontSize: VspTypeSize.heading,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: VspSpace.hairline),
                    Text(
                      isArabic
                          ? 'خبرة الموسم: ${_fmtNum(p.seasonXp)} XP  •  التراكمية: ${_fmtNum(p.lifetimeXp)} XP'
                          : 'Season XP: ${_fmtNum(p.seasonXp)}  •  Lifetime: ${_fmtNum(p.lifetimeXp)} XP',
                      style: const TextStyle(
                        color: VSPColors.textPrimary,
                        fontSize: VspTypeSize.label,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: VspSpace.inset),
          if (nextTier != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isArabic
                      ? 'الدرع التالي: ${nextTier.label(true)}'
                      : 'Next Shield: ${nextTier.label(false)}',
                  style: const TextStyle(
                    color: VSPColors.textSecondary,
                    fontSize: VspTypeSize.label,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  isArabic
                      ? 'متبقي ${_fmtNum(remainingXp)} XP'
                      : '${_fmtNum(remainingXp)} XP left',
                  style: TextStyle(
                    color: nextTier.primaryColor,
                    fontSize: VspTypeSize.label,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: VspSpace.tight),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: xpProgress,
                minHeight: 7,
                backgroundColor: VSPColors.surfaceAlt,
                valueColor: AlwaysStoppedAnimation<Color>(nextTier.primaryColor),
              ),
            ),
          ],
          if (p.currentShield == TeamShieldTier.legendary ||
              p.currentShield == TeamShieldTier.immortal ||
              p.weightedChallenges > 0) ...[
            const SizedBox(height: VSPSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isArabic
                      ? 'شرط Immortal (تحديات موزونة): ${_fmtNum(p.weightedChallenges)} / 60'
                      : 'Immortal Weighted Challenges: ${_fmtNum(p.weightedChallenges)} / 60',
                  style: const TextStyle(
                    color: VSPColors.textSecondary,
                    fontSize: VspTypeSize.label,
                  ),
                ),
                Text(
                  isArabic
                      ? 'إجمالي التحديات: ${p.approvedChallenges}'
                      : 'Total: ${p.approvedChallenges}',
                  style: const TextStyle(
                    color: VSPColors.textPrimary,
                    fontSize: VspTypeSize.label,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: immortalChallengePct,
                minHeight: 6,
                backgroundColor: VSPColors.surfaceAlt,
                valueColor: AlwaysStoppedAnimation<Color>(
                  TeamShieldTier.immortal.primaryColor,
                ),
              ),
            ),
          ],
          const SizedBox(height: VSPSpacing.md),
          Container(
            padding: const EdgeInsets.all(VspSpace.compact),
            decoration: BoxDecoration(
              color: VSPColors.surfaceAlt,
              borderRadius: BorderRadius.circular(VSPRadius.md),
              border: Border.all(color: VSPColors.divider),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic
                          ? 'الترتيب الشهري (${p.monthKey.isEmpty ? "الحالي" : p.monthKey})'
                          : 'Monthly Rank (${p.monthKey.isEmpty ? "Current" : p.monthKey})',
                      style: const TextStyle(
                        color: VSPColors.textSecondary,
                        fontSize: VspTypeSize.caption,
                      ),
                    ),
                    const SizedBox(height: VspSpace.hairline),
                    Text(
                      p.monthlyRank != null
                          ? '#${p.monthlyRank}  •  ${p.monthlyRankingPoints} ${isArabic ? "نقطة" : "pts"}'
                          : (isArabic ? 'غير مصنف بعد هذا الشهر' : 'Unranked this month'),
                      style: const TextStyle(
                        color: VSPColors.accent,
                        fontSize: VspTypeSize.bodySmall,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${p.monthlyWins}W-${p.monthlyDraws}D-${p.monthlyLosses}L',
                  style: const TextStyle(
                    color: VSPColors.textPrimary,
                    fontSize: VspTypeSize.label,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImmortalRewardCard(
    BuildContext context,
    TeamGamificationProfile p,
    bool isArabic,
  ) {
    final reward = p.immortalReward;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: TeamShieldTier.immortal.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(
          color: TeamShieldTier.immortal.primaryColor.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Iconsax.crown_1_copy, color: VSPColors.accent, size: 22),
              const SizedBox(width: VSPSpacing.sm),
              Expanded(
                child: Text(
                  isArabic ? 'جائزة خاصة من VSP' : 'Special VSP Reward',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: VspTypeSize.subtitle,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (reward != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: VSPColors.surface,
                    borderRadius: BorderRadius.circular(VSPRadius.sm),
                  ),
                  child: Text(
                    reward.deliveryStatus,
                    style: const TextStyle(
                      color: VSPColors.accent,
                      fontSize: VspTypeSize.caption,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: VspSpace.tight),
          Text(
            isArabic
                ? 'تأهل فريقك في درع Immortal للحصول على جائزة خاصة من VSP. يرجى تحديد المقاس المطلوب لكل لاعب.'
                : 'Your team qualified at Immortal Shield for a Special VSP Reward. Please select a size for each roster member.',
            style: const TextStyle(
              color: VSPColors.textSecondary,
              fontSize: VspTypeSize.label,
              height: 1.4,
            ),
          ),
          if (reward != null && reward.players.isNotEmpty) ...[
            const SizedBox(height: VSPSpacing.md),
            ...reward.players.map((snap) {
              final canEdit = !reward.sizesLocked &&
                  !snap.duplicateSeasonBlocked &&
                  (p.isCaptain || snap.userId == widget.currentUserId) &&
                  widget.onSubmitImmortalSize != null;
              final isSaving = _savingSizeUsers.contains(snap.userId);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: VSPColors.surface,
                  borderRadius: BorderRadius.circular(VSPRadius.md),
                  border: Border.all(color: VSPColors.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            snap.playerName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: VspTypeSize.bodySmall,
                            ),
                          ),
                          if (snap.duplicateSeasonBlocked)
                            Text(
                              isArabic
                                  ? 'حصل على جائزة شخصية مسبقاً هذا الموسم مع فريق آخر'
                                  : 'Already claimed personal reward this season with another team',
                              style: const TextStyle(
                                color: VSPColors.warning,
                                fontSize: VspTypeSize.caption,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (isSaving)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: VSPColors.accent,
                        ),
                      )
                    else if (canEdit)
                      DropdownButton<String>(
                        dropdownColor: VSPColors.surfaceAlt,
                        underline: const SizedBox.shrink(),
                        value: _jerseySizes.contains(snap.jerseySize)
                            ? snap.jerseySize
                            : null,
                        hint: Text(
                          isArabic ? 'المقاس' : 'Size',
                          style: const TextStyle(
                            color: VSPColors.textSecondary,
                            fontSize: VspTypeSize.label,
                          ),
                        ),
                        items: _jerseySizes
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    s,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: VspTypeSize.label,
                                    ),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) async {
                          if (val == null) return;
                          setState(() => _savingSizeUsers.add(snap.userId));
                          try {
                            await widget.onSubmitImmortalSize!(
                              reward.id,
                              snap.userId,
                              val,
                            );
                          } finally {
                            if (mounted) {
                              setState(() => _savingSizeUsers.remove(snap.userId));
                            }
                          }
                        },
                      )
                    else
                      Text(
                        snap.jerseySize ?? (isArabic ? 'غير محدد' : 'Not set'),
                        style: const TextStyle(
                          color: VSPColors.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: VspTypeSize.label,
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildFreeHourAwardsCard(
    BuildContext context,
    TeamGamificationProfile p,
    bool isArabic,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Iconsax.gift_copy, color: VSPColors.accent, size: 20),
              const SizedBox(width: VSPSpacing.sm),
              Text(
                isArabic
                    ? 'جوائز بطل الشهر (ساعات مجانية)'
                    : 'Monthly Champion Free Hours',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: VspTypeSize.body,
                ),
              ),
            ],
          ),
          const SizedBox(height: VspSpace.compact),
          ...p.freeHourAwards.map((award) {
            final isIssued = award.status == 'issued';
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(VspSpace.compact),
              decoration: BoxDecoration(
                color: VSPColors.surfaceAlt,
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(color: VSPColors.divider),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic
                              ? 'شهر ${award.monthKey} • ${award.governorate}'
                              : '${award.monthKey} • ${award.governorate}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: VspTypeSize.bodySmall,
                          ),
                        ),
                        const SizedBox(height: VspSpace.hairline),
                        Text(
                          isIssued
                              ? (isArabic
                                  ? 'متاحة للاستبدال على أي ملعب في المحافظة بدون تاريخ انتهاء'
                                  : 'Available to redeem at any pitch in governorate — never expires')
                              : (isArabic ? 'تم الاستبدال' : 'Redeemed'),
                          style: TextStyle(
                            color: isIssued ? VSPColors.accent : VSPColors.textSecondary,
                            fontSize: VspTypeSize.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isIssued && p.isCaptain && widget.onRedeemFreeHour != null)
                    TextButton(
                      onPressed: widget.onRedeemFreeHour,
                      child: Text(isArabic ? 'احجز الآن' : 'Redeem'),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMonthlyMissionsCard(
    BuildContext context,
    TeamMissionSummary m,
    bool isArabic,
  ) {
    final nextCh = m.nextChallengeStage;
    final nextWin = m.nextWinStage;
    final nextOpp = m.nextOpponentStage;

    Widget row(String title, int current, (int, int)? next) {
      final target = next?.$1 ?? current;
      final reward = next?.$2;
      final pct = target > 0 ? (current / target).clamp(0.0, 1.0) : 1.0;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: VSPColors.textPrimary,
                      fontSize: VspTypeSize.bodySmall,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  next != null
                      ? '$current/$target (+$reward XP)'
                      : (isArabic ? 'مكتمل ✓' : 'Done ✓'),
                  style: TextStyle(
                    color: next != null ? VSPColors.accent : VSPColors.success,
                    fontSize: VspTypeSize.label,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: VSPSpacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 5,
                backgroundColor: VSPColors.surfaceAlt,
                valueColor: AlwaysStoppedAnimation<Color>(
                  next != null ? VSPColors.accent : VSPColors.success,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isArabic ? 'المهام الشهرية المتدرجة' : 'Progressive Monthly Missions',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: VspTypeSize.body,
                ),
              ),
              Text(
                widget.profile.monthKey,
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VspTypeSize.caption,
                ),
              ),
            ],
          ),
          const SizedBox(height: VSPSpacing.md),
          row(
            isArabic ? 'التحديات المكتملة' : 'Completed Challenges',
            m.challengesCompleted,
            nextCh,
          ),
          row(
            isArabic ? 'الانتصارات' : 'Challenge Wins',
            m.challengeWins,
            nextWin,
          ),
          row(
            isArabic ? 'مواجهة فرق مختلفة' : 'Unique Opponents',
            m.uniqueOpponents,
            nextOpp,
          ),
          row(
            isArabic ? 'المشاركة في بطولة واحدة' : 'Tournament Participation',
            m.tournamentsCompleted >= 1 ? 1 : 0,
            m.tournamentsCompleted >= 1 ? null : (1, 150),
          ),
        ],
      ),
    );
  }

  Widget _buildUnifiedAchievementsCard(
    BuildContext context,
    List<TeamAchievementEntry> items,
    bool isArabic,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic
                ? 'الأوسمة والإنجازات الموثقة (${items.length})'
                : 'Verified Achievements (${items.length})',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: VspTypeSize.body,
            ),
          ),
          const SizedBox(height: VspSpace.compact),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((a) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: VSPColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(VspCorner.panel),
                  border: Border.all(color: VSPColors.accent.withValues(alpha: 0.4)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? a.titleAr : a.titleEn,
                      style: const TextStyle(
                        color: VSPColors.accent,
                        fontWeight: FontWeight.w800,
                        fontSize: VspTypeSize.label,
                      ),
                    ),
                    if ((isArabic ? a.descriptionAr : a.descriptionEn).isNotEmpty)
                      Text(
                        isArabic ? a.descriptionAr : a.descriptionEn,
                        style: const TextStyle(
                          color: VSPColors.textSecondary,
                          fontSize: VspTypeSize.caption,
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStrongestTeamResultsCard(
    BuildContext context,
    List<StrongestTeamParticipationResult> results,
    bool isArabic,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic ? 'سجل بطولة أقوى فريق' : 'Strongest Team Results',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: VspTypeSize.body,
            ),
          ),
          const SizedBox(height: VspSpace.compact),
          ...results.map((r) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(VspSpace.compact),
              decoration: BoxDecoration(
                color: VSPColors.surfaceAlt,
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(color: VSPColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isArabic ? r.titleAr : r.titleEn,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: VspTypeSize.bodySmall,
                          ),
                        ),
                      ),
                      if (r.finalRank != null)
                        Text(
                          '#${r.finalRank} • +${_fmtNum(r.xpAwarded)} XP',
                          style: const TextStyle(
                            color: VSPColors.accent,
                            fontWeight: FontWeight.w900,
                            fontSize: VspTypeSize.label,
                          ),
                        ),
                    ],
                  ),
                  if (r.scores.isNotEmpty) ...[
                    const SizedBox(height: VspSpace.tight),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: r.scores
                          .map((s) => Text(
                                '${isArabic ? s.titleAr : s.titleEn}: ${_fmtNum(s.weightedPoints)}',
                                style: const TextStyle(
                                  color: VSPColors.textSecondary,
                                  fontSize: VspTypeSize.caption,
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSeasonHistoryCard(
    BuildContext context,
    List<TeamSeasonHistoryEntry> history,
    bool isArabic,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic ? 'تاريخ المواسم السابقة' : 'Season History',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: VspTypeSize.body,
            ),
          ),
          const SizedBox(height: VspSpace.compact),
          ...history.map((h) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: VspShieldBadge(tier: h.finalShield, size: 38),
                title: Text(
                  isArabic
                      ? 'موسم ${h.yearNumber} — ${h.finalShield.label(true)}'
                      : 'Season ${h.yearNumber} — ${h.finalShield.label(false)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: VspTypeSize.bodySmall,
                  ),
                ),
                subtitle: Text(
                  isArabic
                      ? '${_fmtNum(h.finalXp)} XP  •  ${h.wins} فوز / ${h.draws} تعادل / ${h.losses} خسارة'
                      : '${_fmtNum(h.finalXp)} XP  •  ${h.wins}W / ${h.draws}D / ${h.losses}L',
                  style: const TextStyle(
                    color: VSPColors.textSecondary,
                    fontSize: VspTypeSize.label,
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
