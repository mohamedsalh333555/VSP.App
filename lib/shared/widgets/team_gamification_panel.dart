import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/constants/egypt_governorates.dart';
import '../../core/ui/tokens/vsp_design_tokens.dart';
import '../../core/ui/tokens/vsp_tokens.dart';
import '../../data/models.dart';
import '../../data/models/team_gamification_models.dart';
import 'gamification/vsp_achievement_card.dart';
import 'gamification/vsp_xp_progress_bar.dart';
import 'shields/vsp_shield_badge.dart';
import 'vsp_reward_reveal_overlay.dart';

/// Displays the complete Season Progress, 3D Shields, Immortal Reward Size Submission,
/// Monthly Free-Hour Awards, Progressive Missions, Unified Achievements,
/// Strongest Team Skill Results, and Season History for a team.
///
/// When [isPrivateView] is false (public [TeamProfileScreen]), private operational
/// details such as monthly mission targets, player jersey sizes, and delivery
/// controls remain strictly hidden.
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

  String _localizeStatus(String status, bool isArabic) {
    final s = status.trim().toLowerCase();
    return switch (s) {
      'pending' => isArabic ? 'قيد التجهيز' : 'Pending',
      'preparing' => isArabic ? 'جاري التحضير' : 'Preparing',
      'ready' => isArabic ? 'جاهز للتسليم' : 'Ready',
      'shipped' => isArabic ? 'تم الشحن' : 'Shipped',
      'delivered' => isArabic ? 'تم التسليم' : 'Delivered',
      'eligible' => isArabic ? 'مؤهل للمقاسات' : 'Eligible',
      'approved' => isArabic ? 'معتمد' : 'Approved',
      'cancelled' => isArabic ? 'ملغى' : 'Cancelled',
      _ => status,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final p = widget.profile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSeasonAndShieldCard(context, p, isArabic),
        const SizedBox(height: VSPSpacing.lg),
        if (widget.isPrivateView &&
            (p.immortalReward != null ||
                p.currentShield == TeamShieldTier.immortal)) ...[
          _buildImmortalRewardCard(context, p, isArabic),
          const SizedBox(height: VSPSpacing.lg),
        ],
        if (widget.isPrivateView && p.freeHourAwards.isNotEmpty) ...[
          _buildFreeHourAwardsCard(context, p, isArabic),
          const SizedBox(height: VSPSpacing.lg),
        ],
        if (widget.isPrivateView && p.missions != null) ...[
          _buildMonthlyMissionsCard(context, p.missions!, isArabic),
          const SizedBox(height: VSPSpacing.lg),
        ],
        if (p.achievements.isNotEmpty) ...[
          _buildUnifiedAchievementsCard(context, p.achievements, isArabic),
          const SizedBox(height: VSPSpacing.lg),
        ],
        if (p.strongestTeamResults.isNotEmpty) ...[
          _buildStrongestTeamResultsCard(context, p.strongestTeamResults, isArabic),
          const SizedBox(height: VSPSpacing.lg),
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
    final tierColor = p.currentShield.primaryColor;
    final isNewNoShield = p.currentShield == TeamShieldTier.none;
    final immortalChallengePct = (p.weightedChallenges / 60.0).clamp(0.0, 1.0);
    final isImmortalComplete = p.weightedChallenges >= 60;

    final recordText = isArabic
        ? '${p.monthlyWins} ف • ${p.monthlyDraws} ت • ${p.monthlyLosses} خ'
        : '${p.monthlyWins}W • ${p.monthlyDraws}D • ${p.monthlyLosses}L';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.lg),
      decoration: BoxDecoration(
        gradient: VSPDSGamification.shieldSurfaceGradient(tierColor),
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(
          color: isNewNoShield
              ? VSPDSColors.white12
              : tierColor.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: const [VSPDSElevation.medium],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  if (isNewNoShield) return;
                  VspRewardRevealOverlay.show(
                    context,
                    title: p.currentShield.label(isArabic),
                    subtitle: isArabic
                        ? 'خبرة الموسم الحالية ${_fmtNum(p.seasonXp)} XP • إجمالي التحديات: ${p.approvedChallenges}'
                        : 'Season XP ${_fmtNum(p.seasonXp)} • ${p.approvedChallenges} verified challenges',
                    badgeLabel: isArabic ? 'الدرع السنوي الرسمي' : 'Annual Official Shield',
                    shieldTier: p.currentShield,
                    accentColor: tierColor,
                    isArabic: isArabic,
                  );
                },
                child: VspShieldBadge(
                  tier: p.currentShield,
                  size: 76,
                  showGlow: true,
                  isArabic: isArabic,
                ),
              ),
              const SizedBox(width: 14),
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
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!p.isOfficialLive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: VSPColors.warning.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: VSPColors.warning.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              isArabic ? 'قبل الإطلاق' : 'Pre-launch',
                              style: const TextStyle(
                                color: VSPColors.warning,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.currentShield.label(isArabic),
                      style: TextStyle(
                        color: isNewNoShield ? VSPColors.white : tierColor,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        _metricTag(
                          label: isArabic ? 'الموسم' : 'Season',
                          value: '${_fmtNum(p.seasonXp)} XP',
                          valueColor: isNewNoShield ? VSPColors.white : tierColor,
                        ),
                        _metricTag(
                          label: isArabic ? 'التراكمية' : 'Lifetime',
                          value: '${_fmtNum(p.lifetimeXp)} XP',
                          valueColor: VSPColors.textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // XP Tier Progress Bar (Current -> Target + Remaining Distance OR Cap Complete)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: VSPDSGamification.arenaDark.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(VSPRadius.lg),
              border: Border.all(color: VSPDSColors.white08),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (nextTier != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          isArabic
                              ? '${p.currentShield.label(true)}  ←  ${nextTier.label(true)}'
                              : '${p.currentShield.label(false)}  →  ${nextTier.label(false)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: VSPColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isArabic
                            ? 'متبقي ${_fmtNum(remainingXp)} XP'
                            : '${_fmtNum(remainingXp)} XP left',
                        style: VSPTypography.numericStyle.copyWith(
                          color: nextTier.primaryColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  VspXpProgressBar(
                    progress: xpProgress,
                    fillColor: nextTier.primaryColor,
                    height: 8,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_fmtNum(p.seasonXp)} / ${_fmtNum(nextReq)} XP',
                        style: VSPTypography.numericStyle.copyWith(
                          color: VSPColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (isNewNoShield)
                        Text(
                          isArabic
                              ? 'العب تحدياتك الأولى لبدء الصعود'
                              : 'Play your first challenges to advance',
                          style: const TextStyle(
                            color: VSPColors.textSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                    ],
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Iconsax.tick_circle_copy,
                            color: VSPDSColors.blue500,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isArabic
                                ? 'تم الوصول لأعلى رتبة في الموسم'
                                : 'Maximum Season Tier Reached',
                            style: const TextStyle(
                              color: VSPColors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${_fmtNum(p.seasonXp)} XP',
                        style: VSPTypography.numericStyle.copyWith(
                          color: tierColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const VspXpProgressBar(
                    progress: 1.0,
                    fillColor: VSPDSColors.blue500,
                    isCompleted: true,
                    height: 8,
                  ),
                ],
                if (p.currentShield == TeamShieldTier.legendary ||
                    p.currentShield == TeamShieldTier.immortal ||
                    p.weightedChallenges > 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          isArabic
                              ? 'شرط Immortal (موزونة): ${_fmtNum(p.weightedChallenges)} / 60'
                              : 'Immortal Challenges: ${_fmtNum(p.weightedChallenges)} / 60',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: VSPColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isArabic
                            ? 'إجمالي التحديات: ${p.approvedChallenges}'
                            : 'Total: ${p.approvedChallenges}',
                        style: VSPTypography.numericStyle.copyWith(
                          color: isImmortalComplete
                              ? VSPDSColors.blue500
                              : VSPColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  VspXpProgressBar(
                    progress: immortalChallengePct,
                    fillColor: TeamShieldTier.immortal.primaryColor,
                    isCompleted: isImmortalComplete,
                    height: 7,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Monthly Competitive Ranking Banner (Clean Sports Telemetry)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              gradient: VSPDSGamification.arenaCardGradient,
              borderRadius: BorderRadius.circular(VSPRadius.md),
              border: Border.all(color: VSPDSColors.white10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic
                            ? 'الترتيب الشهري (${p.monthKey.isEmpty ? "الحالي" : p.monthKey})'
                            : 'Monthly Rank (${p.monthKey.isEmpty ? "Current" : p.monthKey})',
                        style: const TextStyle(
                          color: VSPColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.monthlyRank != null
                            ? '#${p.monthlyRank}  •  ${p.monthlyRankingPoints} ${isArabic ? "نقطة" : "pts"}'
                            : (isArabic
                                ? 'غير مصنف بعد هذا الشهر'
                                : 'Unranked this month'),
                        style: VSPTypography.numericStyle.copyWith(
                          color: p.monthlyRank != null
                              ? VSPDSGamification.podiumGold
                              : VSPColors.textSecondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: VSPDSGamification.arenaElevated,
                    borderRadius: BorderRadius.circular(VSPRadius.full),
                    border: Border.all(color: VSPDSColors.white08),
                  ),
                  child: Text(
                    recordText,
                    style: VSPTypography.numericStyle.copyWith(
                      color: VSPColors.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricTag({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: VSPDSGamification.arenaDark.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(VSPRadius.sm),
        border: Border.all(color: VSPDSColors.white08),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              color: VSPColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: VSPTypography.numericStyle.copyWith(
              color: valueColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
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
    final immortalColor = TeamShieldTier.immortal.primaryColor;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        gradient: VSPDSGamification.shieldSurfaceGradient(immortalColor),
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(
          color: immortalColor.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: immortalColor.withValues(alpha: 0.16),
                  border: Border.all(color: immortalColor.withValues(alpha: 0.45)),
                ),
                alignment: Alignment.center,
                child: Icon(Iconsax.crown_1_copy, color: immortalColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isArabic ? 'جائزة خاصة من VSP' : 'Special VSP Reward',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (reward != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: VSPDSGamification.arenaDark,
                    borderRadius: BorderRadius.circular(VSPRadius.full),
                    border: Border.all(color: immortalColor.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    _localizeStatus(reward.deliveryStatus, isArabic),
                    style: TextStyle(
                      color: immortalColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isArabic
                ? 'تأهل فريقك في درع Immortal للحصول على جائزة خاصة من VSP. يرجى تحديد المقاس المطلوب لكل لاعب.'
                : 'Your team qualified at Immortal Shield for a Special VSP Reward. Please select a size for each roster member.',
            style: const TextStyle(
              color: VSPColors.textSecondary,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          if (reward != null && reward.players.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...reward.players.map((snap) {
              final canEdit = !reward.sizesLocked &&
                  !snap.duplicateSeasonBlocked &&
                  (p.isCaptain || snap.userId == widget.currentUserId) &&
                  widget.onSubmitImmortalSize != null;
              final isSaving = _savingSizeUsers.contains(snap.userId);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: VSPDSGamification.arenaDark,
                  borderRadius: BorderRadius.circular(VSPRadius.md),
                  border: Border.all(color: VSPDSColors.white10),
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
                              fontSize: 13,
                            ),
                          ),
                          if (snap.duplicateSeasonBlocked)
                            Text(
                              isArabic
                                  ? 'حصل على جائزة شخصية مسبقاً هذا الموسم مع فريق آخر'
                                  : 'Already claimed personal reward this season with another team',
                              style: const TextStyle(
                                color: VSPColors.warning,
                                fontSize: 10.5,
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
                        dropdownColor: VSPDSGamification.arenaElevated,
                        underline: const SizedBox.shrink(),
                        value: _jerseySizes.contains(snap.jerseySize)
                            ? snap.jerseySize
                            : null,
                        hint: Text(
                          isArabic ? 'المقاس' : 'Size',
                          style: const TextStyle(
                            color: VSPColors.textSecondary,
                            fontSize: 12,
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
                                      fontSize: 12,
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
                        style: TextStyle(
                          color: immortalColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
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
        gradient: VSPDSGamification.arenaCardGradient,
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(color: VSPDSColors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: VSPDSGamification.podiumGold.withValues(alpha: 0.14),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Iconsax.ticket_discount_copy,
                  color: VSPDSGamification.podiumGold,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isArabic
                      ? 'جوائز بطل الشهر (ساعات مجانية)'
                      : 'Monthly Champion Free Hours',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...p.freeHourAwards.map((award) {
            final isIssued = award.status == 'issued';
            final gov = EgyptGovernorates.getLocalizedName(
              award.governorate,
              isArabic,
            );
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: VSPDSGamification.arenaDark,
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(
                  color: isIssued
                      ? VSPDSGamification.podiumGold.withValues(alpha: 0.35)
                      : VSPDSColors.white08,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic
                              ? 'شهر ${award.monthKey} • $gov'
                              : '${award.monthKey} • $gov',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isIssued
                              ? (isArabic
                                  ? 'متاحة للاستبدال على أي ملعب في المحافظة بدون تاريخ انتهاء'
                                  : 'Available to redeem at any pitch in governorate — never expires')
                              : (isArabic ? 'تم الاستبدال ✓' : 'Redeemed ✓'),
                          style: TextStyle(
                            color: isIssued
                                ? VSPDSGamification.podiumGoldLight
                                : VSPDSColors.blue500,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isIssued && p.isCaptain && widget.onRedeemFreeHour != null)
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: widget.onRedeemFreeHour,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VSPColors.accent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(VSPRadius.full),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          isArabic ? 'احجز الآن' : 'Redeem',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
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

    Widget missionTile({
      required String title,
      required String assetPath,
      required int current,
      required (int, int)? next,
      required Color accentColor,
    }) {
      final target = next?.$1 ?? current.clamp(1, 9999);
      final reward = next?.$2;
      final isDone = next == null;
      final effectiveColor = isDone ? VSPDSColors.tierImmortal : accentColor;

      return Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: ClipPath(
          clipper: const VspChamferClipper(topEndCut: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: VSPDSGamification.arenaSurface,
              border: Border(
                top: const BorderSide(color: VSPDSColors.white08),
                bottom: const BorderSide(color: VSPDSColors.white08),
                right: BorderSide(
                  color: isArabic ? effectiveColor : VSPDSColors.white08,
                  width: isArabic ? 3.0 : 1.0,
                ),
                left: BorderSide(
                  color: isArabic ? VSPDSColors.white08 : effectiveColor,
                  width: isArabic ? 1.0 : 3.0,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      assetPath,
                      width: 36,
                      height: 36,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: VSPColors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            isDone
                                ? (isArabic
                                      ? 'اكتملت كل المراحل'
                                      : 'All stages completed')
                                : (isArabic
                                      ? 'التقدم: $current من $target'
                                      : 'Progress: $current / $target'),
                            style: VSPTypography.numericStyle.copyWith(
                              color: VSPDSGamification.arenaTextSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: effectiveColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(VSPRadius.full),
                        border: Border.all(
                          color: effectiveColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          isDone
                              ? (isArabic ? 'مكتمل' : 'Done')
                              : '+$reward XP',
                          style: VSPTypography.numericStyle.copyWith(
                            color: effectiveColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                VspSegmentedXpBar(
                  totalSteps: target.clamp(1, 8),
                  completedSteps: isDone ? target.clamp(1, 8) : current.clamp(0, target),
                  activeColor: effectiveColor,
                  height: 5,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic
                          ? 'أهداف الشهر التنافسية'
                          : 'Monthly Competitive Targets',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isArabic
                          ? 'مكافآت XP متدرجة هذا الشهر'
                          : 'Tiered XP bonuses available this month',
                      style: const TextStyle(
                        color: VSPDSColors.tierImmortal,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: VSPDSColors.tierImmortal.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(VSPRadius.full),
                  border: Border.all(
                    color: VSPDSColors.tierImmortal.withValues(alpha: 0.28),
                  ),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    widget.profile.monthKey,
                    style: VSPTypography.numericStyle.copyWith(
                      color: VSPDSColors.tierImmortal,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        missionTile(
          title: isArabic ? 'التحديات المكتملة' : 'Completed Challenges',
          assetPath: VSPDSGamificationAssets.badgeChampion,
          current: m.challengesCompleted,
          next: nextCh,
          accentColor: VSPDSGamification.missionCyan,
        ),
        missionTile(
          title: isArabic ? 'الانتصارات' : 'Challenge Wins',
          assetPath: VSPDSGamificationAssets.badgeStreak,
          current: m.challengeWins,
          next: nextWin,
          accentColor: VSPDSGamification.missionAmber,
        ),
        missionTile(
          title: isArabic ? 'مواجهة فرق مختلفة' : 'Unique Opponents',
          assetPath: VSPDSGamificationAssets.badgeRival,
          current: m.uniqueOpponents,
          next: nextOpp,
          accentColor: VSPDSGamification.missionPurple,
        ),
        missionTile(
          title: isArabic ? 'المشاركة في بطولة واحدة' : 'Tournament Participation',
          assetPath: VSPDSGamificationAssets.trophyChampionship,
          current: m.tournamentsCompleted >= 1 ? 1 : 0,
          next: m.tournamentsCompleted >= 1 ? null : (1, 150),
          accentColor: VSPDSGamification.missionImmortal,
        ),
      ],
    );
  }

  Widget _buildUnifiedAchievementsCard(
    BuildContext context,
    List<TeamAchievementEntry> items,
    bool isArabic,
  ) {
    IconData iconForCategory(String cat) => switch (cat) {
      'immortal' => Iconsax.crown_1_copy,
      'streak' => Iconsax.flash_1_copy,
      'tournament' || 'strongest_team' => Iconsax.cup_copy,
      'ranking' => Iconsax.ranking_1_copy,
      _ => Iconsax.medal_star_copy,
    };

    Color colorForCategory(String cat) => switch (cat) {
      'immortal' => TeamShieldTier.immortal.primaryColor,
      'streak' => VSPDSGamification.podiumGold,
      'tournament' || 'strongest_team' => VSPDSGamification.podiumGoldLight,
      'ranking' => VSPDSColors.tierDiamond,
      _ => VSPDSColors.tierElite,
    };

    final featured = items.first;
    final rest = items.skip(1).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isArabic ? 'خزينة الأوسمة الموثقة' : 'Verified Trophy Vault',
              style: const TextStyle(
                color: VSPDSGamification.arenaTextSecondary,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: VSPDSColors.tierImmortal.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(VSPRadius.full),
                border: Border.all(
                  color: VSPDSColors.tierImmortal.withValues(alpha: 0.28),
                ),
              ),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${items.length}',
                  style: VSPTypography.numericStyle.copyWith(
                    color: VSPDSColors.tierImmortal,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        VspAchievementSpotlight(
          title: isArabic ? featured.titleAr : featured.titleEn,
          description: isArabic ? featured.descriptionAr : featured.descriptionEn,
          assetPath: resolveAchievementAsset(
            code: featured.code,
            category: featured.category,
            isUnlocked: true,
          ),
          accentColor: colorForCategory(featured.category),
          isArabic: isArabic,
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = constraints.maxWidth >= 290
                  ? (constraints.maxWidth - 9) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 9,
                runSpacing: 9,
                children: rest.map((a) {
                  return VspAchievementCard(
                    width: cardWidth,
                    title: isArabic ? a.titleAr : a.titleEn,
                    description: isArabic ? a.descriptionAr : a.descriptionEn,
                    icon: iconForCategory(a.category),
                    achievementCode: a.code,
                    assetPath: resolveAchievementAsset(
                      code: a.code,
                      category: a.category,
                      isUnlocked: true,
                    ),
                    accentColor: colorForCategory(a.category),
                    isUnlocked: true,
                    isArabic: isArabic,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ],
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
        gradient: VSPDSGamification.arenaCardGradient,
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(color: VSPDSColors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Iconsax.crown_1_copy,
                color: VSPDSGamification.podiumGold,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                isArabic ? 'سجل بطولة أقوى فريق' : 'Strongest Team Results',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...results.map((r) {
            final rankColor = r.finalRank != null && r.finalRank! <= 3
                ? VSPDSGamification.podiumColor(r.finalRank!)
                : VSPColors.accent;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: VSPDSGamification.arenaDark,
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(color: VSPDSColors.white10),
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
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (r.finalRank != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: rankColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(VSPRadius.full),
                            border: Border.all(
                              color: rankColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            '#${r.finalRank} • +${_fmtNum(r.xpAwarded)} XP',
                            style: VSPTypography.numericStyle.copyWith(
                              color: rankColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (r.scores.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: r.scores
                          .map((s) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: VSPDSGamification.arenaElevated,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${isArabic ? s.titleAr : s.titleEn}: ${_fmtNum(s.weightedPoints)}',
                                  style: const TextStyle(
                                    color: VSPColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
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
        gradient: VSPDSGamification.arenaCardGradient,
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(color: VSPDSColors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic ? 'تاريخ المواسم السابقة' : 'Season History',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 10),
          ...history.map((h) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: VspShieldBadge(
                  tier: h.finalShield,
                  size: 40,
                  isArabic: isArabic,
                ),
                title: Text(
                  isArabic
                      ? 'موسم ${h.yearNumber} — ${h.finalShield.label(true)}'
                      : 'Season ${h.yearNumber} — ${h.finalShield.label(false)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  isArabic
                      ? '${_fmtNum(h.finalXp)} XP  •  ${h.wins} ف / ${h.draws} ت / ${h.losses} خ'
                      : '${_fmtNum(h.finalXp)} XP  •  ${h.wins}W / ${h.draws}D / ${h.losses}L',
                  style: VSPTypography.numericStyle.copyWith(
                    color: VSPColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
