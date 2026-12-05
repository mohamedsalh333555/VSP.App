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
import 'monthly_podium_layout.dart';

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
  int _requestSerial = 0;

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
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final uid = auth.currentUser?.uid;
      final res = await GamificationRepository.instance
          .getMonthlyCompetitiveRanking(
            governorate: widget.selectedLocation,
            throwOnError: true,
          );

      final Set<String> myIds = {};
      if (uid != null && uid.isNotEmpty) {
        final myTeams = await (widget.teamRepository ?? TeamRepository())
            .getTeamsForUser(uid);
        myIds.addAll(myTeams.map((t) => t.id));
      }

      if (!mounted || request != _requestSerial) return;
      final filtered = widget.selectedSport == 'All'
          ? res.teams
          : res.teams
                .where(
                  (t) =>
                      t.sportType.toLowerCase() ==
                      widget.selectedSport.toLowerCase(),
                )
                .toList();

      setState(() {
        _entries = filtered;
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

    if (_entries.isEmpty) {
      return const ChampionEmptyState(
        icon: Iconsax.ranking_1_copy,
        titleArabic: 'لا توجد نتائج لهذا الشهر',
        titleEnglish: 'No standings for this month',
      );
    }

    final layout = MonthlyPodiumLayout.fromEntries(_entries);
    final top3 = layout.podium;
    final rest = layout.standings;
    final myEntryIndex = _entries.indexWhere(
      (e) => _myTeamIds.contains(e.teamId),
    );
    final myEntry = myEntryIndex != -1 ? _entries[myEntryIndex] : null;

    Widget content;
    if (top3.isEmpty) {
      content = ListView.builder(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.of(context).padding.bottom + (myEntry != null ? 90 : 24),
        ),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        itemCount: rest.length,
        itemBuilder: (ctx, i) => VSPFadeInItem(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildRankListItem(
              context,
              rest[i],
              isMyTeam: _myTeamIds.contains(rest[i].teamId),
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
            ...List.generate(rest.length, (index) {
              final entry = rest[index];
              return VSPFadeInItem(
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
              );
            }),
            if (layout.otherTopRanks.isNotEmpty)
              ExpansionTile(
                key: const ValueKey('other-top-rank-teams'),
                title: Text(isArabic ? 'فرق أخرى في المراكز ١–٣' : 'Other teams ranked 1–3'),
                children: [
                  for (final entry in layout.otherTopRanks)
                    _buildRankListItem(
                      context,
                      entry,
                      isMyTeam: _myTeamIds.contains(entry.teamId),
                      isArabic: isArabic,
                    ),
                ],
              ),
          ],
        ),
      );
    }

    return Column(
      children: [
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

  Widget _buildRankListItem(
    BuildContext context,
    MonthlyRankingEntry entry, {
    required bool isMyTeam,
    required bool isArabic,
  }) {
    final name = entry.teamName.replaceFirst(RegExp(r'^\[[^\]]*\]\s*'), '').trim();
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
      trailing: Text(isArabic ? '${entry.rankingPoints} نقطة' : '${entry.rankingPoints} pts'),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TeamProfileScreen(teamId: entry.teamId))),
    );
  }
}
