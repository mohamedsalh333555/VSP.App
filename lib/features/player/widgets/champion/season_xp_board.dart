import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/season_xp_repository.dart';
import '../../../../core/repositories/team_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../shared/widgets/shields/vsp_shield_badge.dart';
import '../../../../shared/widgets/vsp_empty_state.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';
import '../../screens/team_profile_screen.dart';

class SeasonXpBoard extends StatefulWidget {
  const SeasonXpBoard({
    super.key,
    required this.governorate,
    required this.sport,
    this.loadOverride,
  });
  final String governorate;
  final String sport;
  final Future<SeasonXpBoardData> Function()? loadOverride;

  @override
  State<SeasonXpBoard> createState() => _SeasonXpBoardState();
}

class _SeasonXpBoardState extends State<SeasonXpBoard> {
  late Future<SeasonXpBoardData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  @override
  void didUpdateWidget(covariant SeasonXpBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.governorate != widget.governorate ||
        oldWidget.sport != widget.sport ||
        oldWidget.loadOverride != widget.loadOverride) {
      _data = _load();
    }
  }

  Future<SeasonXpBoardData> _load() async {
    if (widget.loadOverride != null) return widget.loadOverride!();
    final userId = context.read<AuthProvider>().currentUser?.uid;
    final location = widget.governorate;
    final sport = widget.sport;
    final repository = context.read<SeasonXpRepository?>() ?? const SeasonXpRepository();
    final teams = userId == null || userId.isEmpty
        ? const <String>{}
        : (await TeamRepository().getTeamsForUser(userId)).map((t) => t.id).toSet();
    return repository.load(
      governorate: location, sport: sport, ownIds: teams,
    );
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() => _data = next);
    try {
      await next;
    } catch (_) {
      // FutureBuilder renders the failure.
    }
  }

  String _number(num n) =>
      n == n.roundToDouble() ? n.toInt().toString() : n.toString();

  void _open(SeasonXpEntry team) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TeamProfileScreen(teamId: team.id),
    ));
  }

  Widget _ownCard(SeasonXpEntry team, bool ar) {
    final next = team.shield.nextTier;
    final gap = next == null ? 0.0 : (next.requiredXp - team.xp).clamp(0, next.requiredXp);
    final left = next == null ? 0.0 : (next.requiredWeightedChallenges - team.challenges)
        .clamp(0, next.requiredWeightedChallenges);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(VspSpace.lg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ar ? 'فريقك' : 'Your team', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: VspSpace.xs),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: VspShieldBadge(tier: team.shield, size: 48, isArabic: ar),
            title: Text(team.name),
            subtitle: Text(team.shield.label(ar)),
            trailing: Text(
              team.rank == null ? (ar ? 'غير مصنّف' : 'Unranked') : '#${team.rank}',
              textDirection: team.rank == null ? null : TextDirection.ltr,
            ),
            onTap: () => _open(team),
          ),
          Text(ar ? 'خبرة الموسم: ${_number(team.xp)} XP' : 'Season XP: ${_number(team.xp)}'),
          if (next != null) ...[
            const SizedBox(height: VspSpace.sm),
            LinearProgressIndicator(
              value: (team.xp / next.requiredXp).clamp(0.0, 1.0).toDouble(),
              color: VSPColors.textPrimary,
              backgroundColor: VSPColors.surfaceAlt,
              semanticsLabel: ar ? 'خبرة الموسم للدرع التالي' : 'Season XP toward the next shield',
            ),
            const SizedBox(height: VspSpace.sm),
            Text(ar
                ? 'الدرع التالي: ${next.label(true)}'
                : 'Next shield: ${next.label(false)}'),
            if (gap > 0)
              Text(ar ? 'باقي ${_number(gap)} XP' : '${_number(gap)} XP to go'),
            if (next.requiredWeightedChallenges > 0) ...[
              if (team.hasEligibleChallengeBalance) ...[
                Text(ar
                    ? 'رصيد التحديات المؤهّلة (موزون): ${_number(team.challenges)} من ${next.requiredWeightedChallenges}'
                    : 'Weighted eligible challenges: ${_number(team.challenges)} of ${next.requiredWeightedChallenges}'),
                if (left > 0)
                  Text(ar ? 'باقي ${_number(left)} من رصيد التحديات' : '${_number(left)} weighted challenges to go'),
              ] else
                Text(ar ? 'رصيد التحديات المؤهّلة مش متاح دلوقتي' : 'Eligible challenge balance is unavailable'),
            ],
            if (gap == 0 && left == 0 &&
                (next.requiredWeightedChallenges == 0 || team.hasEligibleChallengeBalance))
              Text(ar ? 'الدرع بيتحدّث بعد تأكيد الأهلية' : 'The shield updates after eligibility is confirmed'),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return FutureBuilder<SeasonXpBoardData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return VSPEmptyState(
            icon: Icons.error_outline,
            title: ar ? 'تعذّر تحميل ترتيب XP' : 'Could not load XP standings',
            buttonText: ar ? 'حاول تاني' : 'Retry',
            onButtonPressed: _reload,
          );
        }
        final data = snapshot.requireData;
        if (data.year == null) {
          return VSPEmptyState(
            icon: Icons.emoji_events_outlined,
            title: ar ? 'الموسم لسه ما بدأش' : 'No active season yet',
            buttonText: ar ? 'تحديث' : 'Refresh',
            onButtonPressed: _reload,
          );
        }
        final ownIds = {for (final team in data.ownTeams) team.id};
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text(ar ? 'موسم ${data.year}' : '${data.year} season',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: VspSpace.sm),
              for (final team in data.ownTeams) _ownCard(team, ar),
              if (data.hasTeam && data.ownTeams.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(ar
                      ? 'فريقك مش ظاهر في التصفية الحالية'
                      : 'Your team is not in this season or filter'),
                ),
              if (data.leaders.isEmpty)
                VSPEmptyState(
                  icon: Icons.emoji_events_outlined,
                  title: ar ? 'مفيش فرق جمعت XP هنا لسه' : 'No teams have earned XP here yet',
                )
              else ...[
                Text(ar ? 'أفضل ${data.leaders.length} فريق' : 'Top ${data.leaders.length} teams',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: VspSpace.xs),
                for (final team in data.leaders)
                  ListTile(
                    tileColor: ownIds.contains(team.id) ? VSPColors.surfaceAlt : VSPColors.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.sm)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('#${team.rank}', textDirection: TextDirection.ltr),
                      const SizedBox(width: VspSpace.sm),
                      VspTeamMonogram(teamName: team.name, logoUrl: team.logoUrl, size: 30),
                    ]),
                    title: Text(team.name,
                      maxLines: MediaQuery.textScalerOf(context).scale(1) > 1.25 ? 3 : 1,
                      overflow: TextOverflow.ellipsis),
                    subtitle: Text('${_number(team.xp)} XP', textDirection: TextDirection.ltr),
                    trailing: VspShieldBadge(tier: team.shield, size: 32, isArabic: ar),
                    onTap: () => _open(team),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
