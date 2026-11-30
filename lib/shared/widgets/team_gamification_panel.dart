import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/constants/egypt_governorates.dart';
import '../../core/ui/tokens/vsp_design_tokens.dart';
import '../../core/ui/tokens/vsp_tokens.dart';
import '../../data/models.dart';
import '../../data/models/team_gamification_models.dart';
import 'gamification/vsp_achievement_card.dart';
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
  final bool showCurrentShield;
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
    this.showCurrentShield = true,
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
    final next = p.currentShield.nextTier;
    final remaining = next == null ? 0 : (next.requiredXp - p.seasonXp).clamp(0, next.requiredXp);
    final season = isArabic ? p.seasonNameAr : p.seasonNameEn;
    final rank = p.monthlyRank;
    void reveal() => VspRewardRevealOverlay.show(
      context,
      title: p.currentShield.label(isArabic),
      subtitle: '$season · ${_fmtNum(p.seasonXp)} XP',
      badgeLabel: isArabic ? 'درع الموسم' : 'Season shield',
      shieldTier: p.currentShield,
      accentColor: p.currentShield.primaryColor,
      isArabic: isArabic,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.isPrivateView) ...[
          Text(isArabic ? 'ترتيب الشهر · ${p.monthKey}' : 'Monthly standings · ${p.monthKey}'),
          Text(rank == null
              ? (isArabic ? 'لم يُصنّف الفريق بعد' : 'Team not ranked yet')
              : (isArabic ? 'المركز $rank · ${p.monthlyRankingPoints} نقطة' : 'Rank $rank · ${p.monthlyRankingPoints} points'),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: VSPSpacing.md),
        ],
        if (widget.showCurrentShield)
          ListTile(
          contentPadding: EdgeInsets.zero,
          leading: VspShieldBadge(tier: p.currentShield, size: 54, isArabic: isArabic),
          title: Text(p.currentShield.label(isArabic)),
          subtitle: Text(p.isOfficialLive ? season : (isArabic ? 'معاينة · $season' : 'Preview · $season')),
          onTap: p.currentShield == TeamShieldTier.none ? null : reveal,
        )
        else
          Text(p.isOfficialLive ? season : (isArabic ? 'معاينة · $season' : 'Preview · $season')),
        if (next != null) ...[
          const SizedBox(height: VSPSpacing.sm),
          LinearProgressIndicator(
            value: (p.seasonXp / next.requiredXp).clamp(0.0, 1.0).toDouble(),
            semanticsLabel: isArabic ? 'تقدم الخبرة' : 'XP progress',
            color: VSPColors.textPrimary,
            backgroundColor: VSPColors.surfaceAlt,
          ),
        ],
        if (next != null && remaining > 0)
          Text(isArabic ? 'باقي ${_fmtNum(remaining)} نقطة خبرة لدرع ${next.label(true)}' : '${_fmtNum(remaining)} XP to ${next.label(false)}'),
        if (next == TeamShieldTier.immortal) ...[
          const SizedBox(height: VSPSpacing.sm),
          Text(isArabic ? 'التحديات الموزونة: ${_fmtNum(p.weightedChallenges)} من 60' : 'Weighted challenges: ${_fmtNum(p.weightedChallenges)} of 60'),
          LinearProgressIndicator(
            value: (p.weightedChallenges / 60).clamp(0.0, 1.0).toDouble(),
            semanticsLabel: isArabic ? 'تقدم التحديات الموزونة' : 'Weighted challenge progress',
            color: VSPColors.textPrimary,
            backgroundColor: VSPColors.surfaceAlt,
          ),
        ],
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(isArabic ? 'دروع الموسم وتفاصيل التقدم' : 'Season shields and progress'),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isArabic ? 'خبرة الموسم ${_fmtNum(p.seasonXp)} · التراكمية ${_fmtNum(p.lifetimeXp)}' : 'Season XP ${_fmtNum(p.seasonXp)} · Lifetime XP ${_fmtNum(p.lifetimeXp)}'),
            Text(isArabic ? 'تحديات معتمدة ${p.approvedChallenges} · موزونة ${_fmtNum(p.weightedChallenges)}' : '${p.approvedChallenges} verified · ${_fmtNum(p.weightedChallenges)} weighted challenges'),
            Text(isArabic ? '${p.monthlyWins} فوز · ${p.monthlyDraws} تعادل · ${p.monthlyLosses} خسارة' : '${p.monthlyWins} wins · ${p.monthlyDraws} draws · ${p.monthlyLosses} losses'),
            for (final tier in TeamShieldTier.values.where((tier) => tier != TeamShieldTier.none))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: VspShieldBadge(
                  tier: tier,
                  size: 40,
                  isArabic: isArabic,
                  displayState: shieldStateForTier(tier, p.currentShield),
                  showStateMarker: true,
                ),
                title: Text(tier.label(isArabic)),
                subtitle: Text(tier.requiredWeightedChallenges == 0 ? '${_fmtNum(tier.requiredXp)} XP' :
                  (isArabic ? '${_fmtNum(tier.requiredXp)} XP و60 تحديًا موزونًا' : '${_fmtNum(tier.requiredXp)} XP and 60 weighted challenges')),
                trailing: tier == p.currentShield
                    ? Text(isArabic ? 'الحالي' : 'Current')
                    : tier == next
                        ? Text(isArabic ? 'التالي' : 'Next')
                        : null,
              ),
          ],
        ),
      ],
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
    final goals = [
      (isArabic ? 'إكمال التحديات' : 'Complete challenges', m.challengesCompleted, m.nextChallengeStage),
      (isArabic ? 'الفوز بالتحديات' : 'Win challenges', m.challengeWins, m.nextWinStage),
      (isArabic ? 'مواجهة فرق مختلفة' : 'Play different teams', m.uniqueOpponents, m.nextOpponentStage),
      (isArabic ? 'المشاركة في بطولة' : 'Enter a tournament', m.tournamentsCompleted, m.tournamentsCompleted == 0 ? (1, 150) : null),
    ];
    final active = goals.where((g) => g.$3 != null).firstOrNull;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(active == null
        ? (isArabic ? 'اكتملت مهام الشهر' : 'Monthly missions complete')
        : active.$1),
      subtitle: Text(active == null ? widget.profile.monthKey :
        (isArabic ? 'هدف الشهر · ${active.$2} من ${active.$3!.$1}' : 'Monthly goal · ${active.$2} of ${active.$3!.$1}')),
      children: [
        for (final goal in goals)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(goal.$1),
            subtitle: Text(goal.$3 == null ? (isArabic ? 'مكتمل' : 'Complete') : '${goal.$2} / ${goal.$3!.$1} · +${goal.$3!.$2} XP'),
          ),
      ],
    );
  }

  Widget _buildUnifiedAchievementsCard(
    BuildContext context,
    List<TeamAchievementEntry> items,
    bool isArabic,
  ) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(isArabic ? 'سجل الأوسمة (${items.length})' : 'Achievements (${items.length})'),
      children: [for (final item in items)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Image.asset(resolveAchievementAsset(code: item.code, category: item.category, isUnlocked: true), width: 40, height: 40),
          title: Text(isArabic ? item.titleAr : item.titleEn),
          subtitle: Text(isArabic ? item.descriptionAr : item.descriptionEn),
        ),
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
                  displayState: VspShieldState.historical,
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
