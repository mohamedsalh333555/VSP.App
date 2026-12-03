import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/gamification_repository.dart';
import '../../../../core/repositories/team_repository.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models/team_gamification_models.dart';
import '../../../../shared/widgets/shields/vsp_shield_badge.dart';
import '../../../../shared/widgets/vsp_error_state.dart';
import '../../../../shared/widgets/vsp_fade_in_item.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';
import '../../screens/team_profile_screen.dart';
import 'champion_empty_state.dart';
import 'champion_podium_components.dart';

/// Monthly Competitive Ranking Tab (3/1/0 football points per governorate).
/// Strictly separated from Annual Team XP and Tournament placements.
class TeamsRankingTab extends StatefulWidget {
  final dynamic
  teamsStream; // Kept optional for backward widget test compatibility
  final String selectedLocation;
  final String selectedSport;
  final VoidCallback onRetry;
  final TeamRepository? teamRepository;

  const TeamsRankingTab({
    super.key,
    this.teamsStream,
    required this.selectedLocation,
    required this.selectedSport,
    required this.onRetry,
    this.teamRepository,
  });

  @override
  State<TeamsRankingTab> createState() => _TeamsRankingTabState();
}

class _TeamsRankingTabState extends State<TeamsRankingTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _isLoading = true;
  String? _error;
  List<MonthlyRankingEntry> _entries = const [];
  Set<String> _myTeamIds = const {};
  String? _selectedMonth;
  String? _serverMonth;
  int? _cashPoolEgp;
  int _requestSerial = 0;

  static String? _previousMonth(String? month) {
    if (month == null || !RegExp(r'^\d{4}-\d{2}$').hasMatch(month)) return null;
    final parts = month.split('-');
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]) - 1);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  void _selectMonth(String? month) {
    setState(() => _selectedMonth = month);
    _loadRanking();
  }

  @override
  void initState() {
    super.initState();
    _loadRanking();
  }

  @override
  void didUpdateWidget(covariant TeamsRankingTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedLocation != widget.selectedLocation ||
        oldWidget.selectedSport != widget.selectedSport) {
      _loadRanking();
    }
  }

  Future<void> _loadRanking() async {
    final request = ++_requestSerial;
    final requestedMonth = _selectedMonth;
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final uid = auth.currentUser?.uid;
      const pageSize = 100;
      final res = await GamificationRepository.instance
          .getMonthlyCompetitiveRanking(
            governorate: widget.selectedLocation,
            monthKey: requestedMonth,
            sport: widget.selectedSport,
            limit: pageSize,
            throwOnError: true,
          );

      final teams = res.teams.toList();
      final seenIds = teams.map((team) => team.teamId).toSet();
      var pageLength = teams.length;
      var offset = pageLength;
      while (pageLength == pageSize) {
        if (!mounted || request != _requestSerial) return;
        final page = await GamificationRepository.instance.getMonthlyCompetitiveRanking(
          governorate: widget.selectedLocation,
          monthKey: res.monthKey,
          sport: widget.selectedSport,
          limit: pageSize,
          offset: offset,
          throwOnError: true,
        );
        pageLength = page.teams.length;
        offset += pageLength;
        final newTeams = page.teams.where((team) => seenIds.add(team.teamId)).toList();
        if (newTeams.isEmpty) break;
        teams.addAll(newTeams);
      }

      final Set<String> myIds = {};
      if (uid != null && uid.isNotEmpty) {
        final myTeams = await (widget.teamRepository ?? TeamRepository())
            .getTeamsForUser(uid);
        myIds.addAll(myTeams.map((t) => t.id));
      }

      if (!mounted || request != _requestSerial) return;
      setState(() {
        if (requestedMonth == null) _serverMonth = res.monthKey;
        _entries = teams;
        _cashPoolEgp = res.cashPoolEgp;
        _myTeamIds = myIds;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || request != _requestSerial) return;
      setState(() {
        _error = Localizations.localeOf(context).languageCode == 'ar'
            ? 'تعذر تحميل الترتيب. حاول مرة أخرى.'
            : 'Could not load standings. Please try again.';
        _isLoading = false;
      });
    }
  }

  void _showMostActiveModal(BuildContext context, bool isArabic) {
    final ranking = GamificationRepository.instance.getMostActiveTeamsRanking(
      governorate: widget.selectedLocation,
      throwOnError: true,
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VSPColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(VSPRadius.xl)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        maxChildSize: 0.9,
        minChildSize: 0.45,
        expand: false,
        builder: (_, ctrl) => FutureBuilder<List<MostActiveTeamEntry>>(
          future: ranking,
          builder: (ctx, snap) {
            final rows = snap.data ?? const [];
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isArabic
                        ? 'الأكثر نشاطًا هذا الموسم'
                        : 'Most Active Teams (Annual)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isArabic
                        ? 'حسب عدد التحديات المعتمدة خلال الموسم.'
                        : 'By verified completed challenges this season.',
                    style: const TextStyle(
                      color: VSPColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (snap.connectionState == ConnectionState.waiting)
                    const Expanded(
                      child: Center(
                        child: CircularProgressIndicator(
                          color: VSPColors.accent,
                        ),
                      ),
                    )
                  else if (snap.hasError)
                    Expanded(
                      child: Center(
                        child: Text(isArabic ? 'تعذر تحميل الترتيب' : 'Could not load standings'),
                      ),
                    )
                  else if (rows.isEmpty)
                    Expanded(
                      child: Center(
                        child: Text(
                          isArabic
                              ? 'لا توجد تحديات مكتملة في هذا الموسم حتى الآن.'
                              : 'No completed challenges recorded yet.',
                          style: const TextStyle(
                            color: VSPColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        controller: ctrl,
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, color: VSPColors.divider),
                        itemBuilder: (_, i) {
                          final r = rows[i];
                          final city = EgyptGovernorates.getLocalizedName(r.governorate, isArabic);
                          final name = r.teamName.replaceFirst(RegExp(r'^\[[^\]]*\]\s*'), '').trim();
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: VSPSpacing.xs),
                            child: Row(
                              children: [
                                SizedBox(width: 24, child: Text('${r.activityRank}', style: Theme.of(context).textTheme.labelLarge)),
                                const SizedBox(width: VSPSpacing.xs),
                                VspTeamMonogram(teamName: name, logoUrl: r.logoUrl, size: 32),
                                const SizedBox(width: VSPSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(name.isEmpty ? r.teamName : name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                                      if (widget.selectedLocation == 'All')
                                        Text(city, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: VSPColors.textSecondary)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: VSPSpacing.xs),
                                if (r.currentShield != TeamShieldTier.none)
                                  VspShieldBadge(tier: r.currentShield, size: 40, isArabic: isArabic)
                                else
                                  const SizedBox(width: 40),
                                const SizedBox(width: VSPSpacing.xs),
                                Text(isArabic ? '${r.approvedChallenges} تحدٍ' : '${r.approvedChallenges} ch', style: Theme.of(context).textTheme.titleSmall),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: VSPColors.accent),
      );
    }
    if (_error != null) {
      return VSPErrorState(
        customMessage: _error,
        onRetry: () {
          _loadRanking();
          widget.onRetry();
        },
      );
    }

    final shownMonth = _selectedMonth ?? _serverMonth;
    final previous = _previousMonth(_serverMonth);
    final headerBanner = Padding(
      padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: VSPSpacing.xs,
        children: [
        Text(isArabic ? 'الترتيب الشهري · ${shownMonth ?? ""}' : 'Monthly standings · ${shownMonth ?? ""}', style: Theme.of(context).textTheme.titleMedium),
        if (previous != null)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: VSPColors.textPrimary),
            onPressed: () => _selectMonth(_selectedMonth == null ? previous : null),
            child: Text(_selectedMonth == null ? (isArabic ? 'الشهر السابق' : 'Previous month') : (isArabic ? 'الشهر الحالي' : 'Current month')),
          ),
        TextButton(
          onPressed: () => showModalBottomSheet<void>(context: context, builder: (context) => SafeArea(
            child: Padding(padding: const EdgeInsets.all(VSPSpacing.lg), child: Text(isArabic
              ? 'أول تحدٍ مؤكد يدخّل الفريق الترتيب تلقائيًا، حتى لو خسر. الفوز 3 نقاط، التعادل نقطة، الخسارة صفر. فك التعادل: الفوز، ثم المواجهات المباشرة، ثم الأقل لعبًا.${_cashPoolEgp == null ? "" : "\nالجوائز النقدية لأول 10 فرق: $_cashPoolEgp ج.م."}'
              : 'Teams enter automatically after their first confirmed challenge, even with a loss. Win: 3 points; draw: 1; loss: 0. Ties: wins, head-to-head, then fewest matches.${_cashPoolEgp == null ? "" : "\nCash prizes for the top 10 teams: EGP $_cashPoolEgp."}')),
          )),
          style: TextButton.styleFrom(foregroundColor: VSPColors.textPrimary),
          child: Text(isArabic ? 'الجوائز والقواعد' : 'Rewards & rules'),
        ),
        TextButton(style: TextButton.styleFrom(foregroundColor: VSPColors.textPrimary), onPressed: () => _showMostActiveModal(context, isArabic), child: Text(isArabic ? 'الأكثر نشاطًا' : 'Most active')),
      ]),
    );

    if (_entries.isEmpty) {
      return Column(
        children: [
          headerBanner,
          const Expanded(child: ChampionEmptyState(icon: Iconsax.ranking_1_copy, titleArabic: 'لا توجد نتائج لهذا الشهر', titleEnglish: 'No standings for this month')),
        ],
      );
    }

    final top3 = _entries.take(3).toList();
    final showPodium = top3.length == 3 &&
        top3.map((team) => team.governorate).toSet().length == 1 &&
        [0, 1, 2].every((i) => top3[i].rank == i + 1 && !top3[i].needsTieReview);
    final rest = _entries.skip(showPodium ? 3 : 0).toList();
    final myEntryIndex = _entries.indexWhere(
      (e) => _myTeamIds.contains(e.teamId),
    );
    final myEntry = myEntryIndex != -1 ? _entries[myEntryIndex] : null;

    Widget content;
    if (!showPodium) {
      content = ListView.builder(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.of(context).padding.bottom + (myEntry != null ? 90 : 24),
        ),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        itemCount: _entries.length,
        itemBuilder: (ctx, i) => VSPFadeInItem(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildRankListItem(
              context,
              _entries[i],
              isMyTeam: _myTeamIds.contains(_entries[i].teamId),
              isArabic: isArabic,
            ),
          ),
        ),
      );
    } else {
      content = SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: VSPScrollPadding.forList(
          context,
          hasFloatingNavBar: true,
          top: 4,
        ).copyWith(bottom: myEntry != null ? 96.0 : 40.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: VSPDSGamification.arenaSurface,
                border: const Border(
                  bottom: BorderSide(color: VSPDSColors.white08),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: VSPFadeInItem(
                      index: 1,
                      child: ChampionPodiumItem(
                        rank: top3[1].rank,
                        name: top3[1].teamName,
                        logo: top3[1].logoUrl,
                        points: top3[1].rankingPoints,
                        rewardLabel: _rewardLabel(top3[1], isArabic),
                        currentShield: top3[1].currentShield,
                        badgeIcon: Iconsax.medal_star_copy,
                        borderColor: VSPDSGamification.podiumSilver,
                        bgColor: VSPDSGamification.podiumSilverSurface,
                        isMyTeam: _myTeamIds.contains(top3[1].teamId),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TeamProfileScreen(teamId: top3[1].teamId),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: VSPFadeInItem(
                      index: 0,
                      child: ChampionPodiumItem(
                        rank: top3[0].rank,
                        name: top3[0].teamName,
                        logo: top3[0].logoUrl,
                        points: top3[0].rankingPoints,
                        rewardLabel: _rewardLabel(top3[0], isArabic),
                        currentShield: top3[0].currentShield,
                        badgeIcon: Iconsax.crown_1_copy,
                        borderColor: VSPDSGamification.podiumGold,
                        bgColor: VSPDSGamification.podiumGoldSurface,
                        isCenter: true,
                        isMyTeam: _myTeamIds.contains(top3[0].teamId),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TeamProfileScreen(teamId: top3[0].teamId),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: VSPFadeInItem(
                      index: 2,
                      child: ChampionPodiumItem(
                        rank: top3[2].rank,
                        name: top3[2].teamName,
                        logo: top3[2].logoUrl,
                        points: top3[2].rankingPoints,
                        rewardLabel: _rewardLabel(top3[2], isArabic),
                        currentShield: top3[2].currentShield,
                        badgeIcon: Iconsax.award_copy,
                        borderColor: VSPDSGamification.podiumBronze,
                        bgColor: VSPDSGamification.podiumBronzeSurface,
                        isMyTeam: _myTeamIds.contains(top3[2].teamId),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TeamProfileScreen(teamId: top3[2].teamId),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_cashPoolEgp != null)
              _buildZoneHeader(
                icon: Iconsax.money_recive_copy,
                title: isArabic ? 'الجوائز النقدية · 1–10' : 'Cash prizes · 1–10',
                color: VSPColors.medalGold,
              ),
            const SizedBox(height: 8),
            ...List.generate(rest.length, (index) {
              final entry = rest[index];
              final prevRank = index == 0 ? 3 : rest[index - 1].rank;
              final showCompZoneHeader =
                  _cashPoolEgp != null && prevRank <= 10 && entry.rank >= 11;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showCompZoneHeader) ...[
                    const SizedBox(height: 8),
                    _buildZoneHeader(
                      icon: Iconsax.ranking_1_copy,
                      title: isArabic
                          ? 'المنافسة · +11'
                          : 'Competition · 11+',
                      color: VSPColors.textSecondary,
                    ),
                    const SizedBox(height: 8),
                  ],
                  VSPFadeInItem(
                    index: index + 3,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildRankListItem(
                        context,
                        entry,
                        isMyTeam: _myTeamIds.contains(entry.teamId),
                        isArabic: isArabic,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      );
    }

    return Column(
      children: [
        headerBanner,
        Expanded(
          child: myEntry != null
              ? Stack(
                  children: [
                    RefreshIndicator(onRefresh: _loadRanking, child: content),
                    Positioned(
                      bottom: 12,
                      left: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: VSPColors.surfaceAlt.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(VSPRadius.lg),
                          border: Border.all(
                            color: VSPColors.divider,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (myEntry.currentShield != TeamShieldTier.none)
                              VspShieldBadge(tier: myEntry.currentShield, size: 40, isArabic: isArabic),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${myEntry.teamName} • ${isArabic ? 'المركز #${myEntry.rank}' : 'Rank #${myEntry.rank}'}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _rewardLabel(myEntry, isArabic) ?? (isArabic
                                        ? '${myEntry.matchesPlayed} مباراة'
                                        : '${myEntry.matchesPlayed} played'),
                                    style: const TextStyle(
                                      color: VSPColors.textSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Text(isArabic ? '${myEntry.rankingPoints} نقطة' : '${myEntry.rankingPoints} pts'),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : RefreshIndicator(onRefresh: _loadRanking, child: content),
        ),
      ],
    );
  }

  Widget _buildZoneHeader({
    required IconData icon,
    required String title,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: VSPSpacing.sm,
        vertical: VSPSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: VSPColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _rewardLabel(MonthlyRankingEntry entry, bool isArabic) {
    if (entry.needsTieReview) {
      return isArabic ? 'تعادل' : 'Tied';
    }
    final cash = entry.expectedCashEgp;
    if (cash == null || cash <= 0) return null;
    return isArabic ? '$cash ج.م' : '$cash EGP';
  }

  Widget _buildRankListItem(
    BuildContext context,
    MonthlyRankingEntry entry, {
    required bool isMyTeam,
    required bool isArabic,
  }) {
    final name = entry.teamName.replaceFirst(RegExp(r'^\[[^\]]*\]\s*'), '').trim();
    final reward = _rewardLabel(entry, isArabic);
    final city = EgyptGovernorates.getLocalizedName(entry.governorate, isArabic);
    return ListTile(
      tileColor: isMyTeam ? VSPColors.surfaceAlt : VSPColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.sm)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 30, child: Text('#${entry.rank}', textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.labelLarge)),
        const SizedBox(width: 6),
        VspTeamMonogram(teamName: name, logoUrl: entry.logoUrl, size: 32),
      ]),
      title: Row(
        children: [
          Expanded(
            child: Text(
              name.isEmpty ? entry.teamName : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          if (entry.currentShield != TeamShieldTier.none)
            VspShieldBadge(tier: entry.currentShield, size: 36, isArabic: isArabic),
        ],
      ),
      subtitle: Text(isArabic
        ? '$city · ${entry.wins} فوز · ${entry.draws} تعادل · ${entry.losses} خسارة'
        : '$city · ${entry.wins}W ${entry.draws}D ${entry.losses}L'),
      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(isArabic ? '${entry.rankingPoints} نقطة' : '${entry.rankingPoints} pts'),
        if (reward != null) Text(reward, style: Theme.of(context).textTheme.labelSmall),
      ]),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TeamProfileScreen(teamId: entry.teamId))),
    );
  }
}

