import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/team_gamification_models.dart';

class SeasonXpEntry {
  const SeasonXpEntry({
    required this.id,
    required this.name,
    required this.logoUrl,
    required this.shield,
    required this.xp,
    required this.challenges,
    this.hasEligibleChallengeBalance = true,
    required this.rank,
  });

  final String id;
  final String name;
  final String? logoUrl;
  final TeamShieldTier shield;
  final double xp;
  final double challenges;
  final bool hasEligibleChallengeBalance;
  final int? rank;

  factory SeasonXpEntry.fromRow(Map<String, dynamic> row, int? rank) {
    final team = row['team'] as Map;
    final count = row['weighted_challenges_count'];
    final verifiedCount = count is num && count.isFinite && count >= 0;
    return SeasonXpEntry(
      id: row['team_id'] as String,
      name: ((team['name'] ?? '') as String)
          .replaceFirst(RegExp(r'^\[[^\]]*\]\s*'), ''),
      logoUrl: team['logo_url'] as String?,
      shield: TeamShieldTier.fromCode(row['current_shield'] as String?),
      xp: (row['total_xp'] as num).toDouble(),
      challenges: verifiedCount ? count.toDouble() : 0,
      hasEligibleChallengeBalance: verifiedCount,
      rank: rank,
    );
  }

  static List<SeasonXpEntry> fromRows(Object? rows) {
    if (rows is! List) throw const FormatException('Invalid XP standings');
    return [
      for (final raw in rows.cast<Map>())
        SeasonXpEntry.fromRow(
          Map<String, dynamic>.from(raw),
          (raw['rank'] as num?)?.toInt(),
        ),
    ];
  }
}

typedef SeasonXpBoardData = ({
  int? year,
  List<SeasonXpEntry> leaders,
  List<SeasonXpEntry> ownTeams,
  bool hasTeam,
});

class SeasonXpRepository {
  const SeasonXpRepository();

  String? _filter(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty || trimmed.toLowerCase() == 'all' ? null : trimmed;
  }

  Future<SeasonXpBoardData> load({
    required String governorate,
    required String sport,
    required Set<String> ownIds,
  }) async {
    final result = await Supabase.instance.client.rpc('get_season_xp_board', params: {
      'p_governorate': _filter(governorate),
      'p_sport': _filter(sport),
      'p_own_team_ids': ownIds.toList(),
    });
    if (result is! Map) throw const FormatException('Invalid XP standings');
    return (
      year: (result['season_year'] as num?)?.toInt(),
      leaders: SeasonXpEntry.fromRows(result['leaders']),
      ownTeams: SeasonXpEntry.fromRows(result['own_teams']),
      hasTeam: ownIds.isNotEmpty,
    );
  }
}
