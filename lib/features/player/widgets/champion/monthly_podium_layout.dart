import '../../../../data/models/team_gamification_models.dart';

/// Splits the server standings for display only. Official ranks are not
/// recalculated: ties and equal ranks across governorates remain unchanged.
class MonthlyPodiumLayout {
  final List<MonthlyRankingEntry> podium;
  final List<MonthlyRankingEntry> standings;
  final List<MonthlyRankingEntry> otherTopRanks;

  const MonthlyPodiumLayout._(this.podium, this.standings, this.otherTopRanks);

  factory MonthlyPodiumLayout.fromEntries(List<MonthlyRankingEntry> entries) {
    final teamIds = <String>{};
    final unique = entries.where((entry) {
      final id = entry.teamId.trim();
      return id.isEmpty || teamIds.add(id);
    }).toList();
    final cohorts = unique
        .map((entry) => (
              entry.governorate.trim().toLowerCase(),
              entry.sportType.trim().toLowerCase(),
            ))
        .toSet();
    // Runner-up in another league is not runner-up to this winner.
    if (cohorts.length > 1) {
      return MonthlyPodiumLayout._(
        const [],
        List.unmodifiable(unique),
        const [],
      );
    }
    final firstByRank = <int, MonthlyRankingEntry>{};
    for (final entry in unique) {
      if (entry.rank >= 1 && entry.rank <= 3) {
        firstByRank.putIfAbsent(entry.rank, () => entry);
      }
    }
    if (firstByRank.length != 3) {
      return MonthlyPodiumLayout._(
        const [],
        List.unmodifiable(unique),
        const [],
      );
    }

    final podium = [for (final rank in [1, 2, 3]) firstByRank[rank]!];
    final other = unique.where((entry) => entry.rank < 4 && !podium.contains(entry));
    final ordered = unique.indexed.where((row) => row.$2.rank >= 4).toList()
      ..sort((a, b) {
        final byRank = a.$2.rank.compareTo(b.$2.rank);
        return byRank == 0 ? a.$1.compareTo(b.$1) : byRank;
      });
    return MonthlyPodiumLayout._(
      List.unmodifiable(podium),
      List.unmodifiable(ordered.map((row) => row.$2)),
      List.unmodifiable(other),
    );
  }
}
