import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/constants/egypt_governorates.dart';
import '../../core/ui/tokens/vsp_design_tokens.dart';
import '../../core/ui/tokens/vsp_tokens.dart';
import '../../core/ui/tokens/vsp_type_size.dart';
import '../../data/models.dart';
import '../../data/models/team_gamification_models.dart';
import 'gamification/vsp_achievement_card.dart';
import 'shields/vsp_shield_badge.dart';
import 'vsp_reward_reveal_overlay.dart';
import 'vsp_compact_section.dart';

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
          Material(
            color: VSPColors.surface,
            borderRadius: BorderRadius.circular(VSPRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(VSPRadius.md),
              onTap: p.currentShield == TeamShieldTier.none ? null : reveal,
              child: Padding(
                padding: const EdgeInsets.all(VSPSpacing.lg),
                child: Row(children: [
                  VspShieldBadge(tier: p.currentShield, size: 112, isArabic: isArabic),
                  const SizedBox(width: VSPSpacing.md),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(isArabic ? 'درع الموسم' : 'Season shield', style: Theme.of(context).textTheme.labelMedium),
                    Text(p.currentShield.label(isArabic), style: Theme.of(context).textTheme.headlineSmall),
                    Text('${_fmtNum(p.seasonXp)} XP', textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.titleMedium),
                    Text(p.isOfficialLive ? season : (isArabic ? 'معاينة · $season' : 'Preview · $season'), style: Theme.of(context).textTheme.bodySmall),
                  ])),
                ]),
              ),
            ),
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
        if (next == null)
          Text(isArabic ? 'وصلت لأعلى درع في الموسم' : 'Highest season shield reached'),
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
        const SizedBox(height: VSPSpacing.md),
        VspCompactSection(
          title: Text(isArabic ? 'دروع الموسم' : 'Season shields'),
          children: [
            Text(isArabic ? 'خبرة الموسم ${_fmtNum(p.seasonXp)} · التراكمية ${_fmtNum(p.lifetimeXp)}' : 'Season XP ${_fmtNum(p.seasonXp)} · Lifetime XP ${_fmtNum(p.lifetimeXp)}'),
            Text(isArabic ? 'تحديات معتمدة ${p.approvedChallenges} · موزونة ${_fmtNum(p.weightedChallenges)}' : '${p.approvedChallenges} verified · ${_fmtNum(p.weightedChallenges)} weighted challenges'),
            Text(isArabic ? '${p.monthlyWins} فوز · ${p.monthlyDraws} تعادل · ${p.monthlyLosses} خسارة' : '${p.monthlyWins} wins · ${p.monthlyDraws} draws · ${p.monthlyLosses} losses'),
            const SizedBox(height: VSPSpacing.md),
            LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth >= 260 && MediaQuery.textScalerOf(context).scale(12) < 18 ? 3 : 2;
              final width = (constraints.maxWidth - (columns - 1) * VSPSpacing.sm) / columns;
              return Wrap(spacing: VSPSpacing.sm, runSpacing: VSPSpacing.sm, children: [
                for (final tier in TeamShieldTier.values.where((tier) => tier != TeamShieldTier.none))
                  SizedBox(width: width, child: Container(
                    padding: const EdgeInsets.symmetric(vertical: VSPSpacing.md, horizontal: VSPSpacing.xs),
                    decoration: BoxDecoration(color: VSPColors.background, borderRadius: BorderRadius.circular(VSPRadius.sm),
                      border: tier == p.currentShield ? Border.all(color: VSPColors.textSecondary) : null),
                    child: Column(children: [
                      VspShieldBadge(tier: tier, size: 64, isArabic: isArabic, displayState: shieldStateForTier(tier, p.currentShield), showStateMarker: true),
                      const SizedBox(height: VSPSpacing.xs),
                      Text(tier.label(isArabic), textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge),
                      Text('${_fmtNum(tier.requiredXp)} XP', textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.labelSmall),
                      if (tier.requiredWeightedChallenges != 0) Text(isArabic ? '60 تحديًا' : '60 challenges', textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
                      if (tier == p.currentShield) Text(isArabic ? 'الحالي' : 'Current', style: Theme.of(context).textTheme.labelSmall)
                      else if (tier == next) Text(isArabic ? 'التالي' : 'Next', style: Theme.of(context).textTheme.labelSmall),
                    ]),
                  )),
              ]);
            }),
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
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: VSPColors.surfaceAlt,
                ),
                alignment: Alignment.center,
                child: Icon(Iconsax.crown_1_copy, color: immortalColor, size: 20),
              ),
              const SizedBox(width: VspSpace.compact),
              Expanded(
                child: Text(
                  isArabic ? 'جائزة خاصة من VSP' : 'Special VSP reward',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: VspTypeSize.subtitle,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (reward != null)
                Flexible(
                  child: Text(
                    _localizeStatus(reward.deliveryStatus, isArabic),
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: immortalColor,
                      fontSize: VspTypeSize.caption,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: VSPSpacing.sm),
          Text(
            isArabic
                ? 'حدد مقاس القميص لكل لاعب.'
                : 'Select a shirt size for each player.',
            style: const TextStyle(
              color: VSPColors.textSecondary,
              fontSize: VspTypeSize.label,
              height: 1.45,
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
                        dropdownColor: VSPDSGamification.arenaElevated,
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
                        style: TextStyle(
                          color: immortalColor,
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
              const SizedBox(width: VspSpace.compact),
              Expanded(
                child: Text(
                  isArabic
                      ? 'جوائز بطل الشهر (ساعات مجانية)'
                      : 'Monthly Champion Free Hours',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: VspTypeSize.body,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: VspSpace.compact),
          ...p.freeHourAwards.map((award) {
            final isIssued = award.status == 'issued';
            final gov = EgyptGovernorates.getLocalizedName(
              award.governorate,
              isArabic,
            );
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(VSPSpacing.md),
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
                            fontSize: VspTypeSize.bodySmall,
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
                            fontSize: VspTypeSize.caption,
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
                            fontSize: VspTypeSize.label,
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
      (isArabic ? 'المشاركة في بطولة' : 'Enter a tournament', m.tournamentsCompleted >= 1 ? 1 : 0, m.tournamentsCompleted >= 1 ? null : (1, 150)),
    ];
    final completed = goals.where((g) => g.$3 == null).length;
    return VspCompactSection(
      title: Text(isArabic ? 'مهام الشهر' : 'Monthly missions'),
      subtitle: Text(isArabic ? '$completed من ${goals.length} مكتملة' : '$completed of ${goals.length} complete'),
      children: [
        for (final goal in goals)
          Padding(
            padding: const EdgeInsets.only(top: VSPSpacing.sm),
            child: Container(
              decoration: BoxDecoration(color: VSPColors.background, borderRadius: BorderRadius.circular(VSPRadius.sm)),
              padding: const EdgeInsets.all(VSPSpacing.md),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(goal.$1, style: Theme.of(context).textTheme.titleSmall)),
                  if (goal.$3 != null)
                    Text('+${goal.$3!.$2} XP', textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.labelMedium)
                  else const Icon(Icons.check_circle_outline, color: VSPColors.textPrimary, size: 20),
                ]),
                const SizedBox(height: VSPSpacing.sm),
                LinearProgressIndicator(value: goal.$3 == null ? 1.0 : (goal.$2 / goal.$3!.$1).clamp(0.0, 1.0).toDouble(), color: VSPColors.textPrimary, backgroundColor: VSPColors.surfaceAlt, borderRadius: BorderRadius.circular(VSPRadius.full)),
                const SizedBox(height: VSPSpacing.xs),
                Text(goal.$3 == null ? (isArabic ? 'مكتمل' : 'Complete') : (isArabic ? '${goal.$2} من ${goal.$3!.$1}' : '${goal.$2} of ${goal.$3!.$1}'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: VSPColors.textSecondary)),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _buildUnifiedAchievementsCard(
    BuildContext context,
    List<TeamAchievementEntry> items,
    bool isArabic,
  ) {
    return VspCompactSection(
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
              const SizedBox(width: VSPSpacing.sm),
              Text(
                isArabic ? 'سجل بطولة أقوى فريق' : 'Strongest Team Results',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: VspTypeSize.subtitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: VspSpace.compact),
          ...results.map((r) {
            final rankColor = r.finalRank != null && r.finalRank! <= 3
                ? VSPDSGamification.podiumColor(r.finalRank!)
                : VSPColors.accent;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(VSPSpacing.md),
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
                            fontSize: VspTypeSize.bodySmall,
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
                              fontSize: VspTypeSize.label,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (r.scores.isNotEmpty) ...[
                    const SizedBox(height: VSPSpacing.sm),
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
                                    fontSize: VspTypeSize.caption,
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
            isArabic ? 'سجل المواسم' : 'Season History',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: VspTypeSize.subtitle,
            ),
          ),
          const SizedBox(height: VspSpace.compact),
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
                    fontSize: VspTypeSize.bodySmall,
                  ),
                ),
                subtitle: Text(
                  isArabic
                      ? '${_fmtNum(h.finalXp)} XP  •  ${h.wins} ف / ${h.draws} ت / ${h.losses} خ'
                      : '${_fmtNum(h.finalXp)} XP  •  ${h.wins}W / ${h.draws}D / ${h.losses}L',
                  style: VSPTypography.numericStyle.copyWith(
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
