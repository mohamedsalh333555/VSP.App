import '../../../../data/models/team_gamification_models.dart';

/// Display server-issued positions without changing or inventing ranks.
class MonthlyPodiumLayout {
  final List<MonthlyRankingEntry> podium;
  final List<MonthlyRankingEntry> standings;

  const MonthlyPodiumLayout._(this.podium, this.standings);

  factory MonthlyPodiumLayout.fromEntries(List<MonthlyRankingEntry> entries) {
    final teamIds = <String>{};
    final ordered = entries.indexed.where((row) {
      final id = row.$2.teamId.trim();
      return id.isEmpty || teamIds.add(id);
    }).toList()
      ..sort((a, b) {
        final byRank = a.$2.rank.compareTo(b.$2.rank);
        return byRank == 0 ? a.$1.compareTo(b.$1) : byRank;
      });
    final unique = ordered.map((row) => row.$2).toList();
    final top = unique.where((entry) => entry.rank >= 1 && entry.rank <= 3).toList();

    // When first or second is shared, a three-slot podium would always
    // separate those tied teams. Keep them adjacent in one ordered list.
    if (top.length < 3 ||
        top[0].rank != 1 ||
        top[1].rank != 2 ||
        top[2].rank != 3) {
      return MonthlyPodiumLayout._(const [], List.unmodifiable(unique));
    }

    final podium = top.take(3).toList();
    return MonthlyPodiumLayout._(
      List.unmodifiable(podium),
      List.unmodifiable(unique.where((entry) => !podium.contains(entry))),
    );
  }
}
