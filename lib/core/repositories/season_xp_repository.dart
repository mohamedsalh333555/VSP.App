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
    required this.rank,
  });

  final String id;
  final String name;
  final String? logoUrl;
  final TeamShieldTier shield;
  final double xp;
  final double challenges;
  final int? rank;

  factory SeasonXpEntry.fromRow(Map<String, dynamic> row, int? rank) {
    final team = row['team'] as Map;
    return SeasonXpEntry(
      id: row['team_id'] as String,
      name: ((team['name'] ?? '') as String)
          .replaceFirst(RegExp(r'^\[[^\]]*\]\s*'), ''),
      logoUrl: team['logo_url'] as String?,
      shield: TeamShieldTier.fromCode(row['current_shield'] as String?),
      xp: (row['total_xp'] as num).toDouble(),
      challenges: (row['weighted_challenges_count'] as num?)?.toDouble() ?? 0,
      rank: rank,
    );
  }

  static List<SeasonXpEntry> ranked(List<Map<String, dynamic>> rows) {
    var rank = 0;
    num? previous;
    return [
      for (final (i, row) in rows.indexed)
        (() {
          final xp = row['total_xp'] as num;
          if (xp != previous) rank = i + 1;
          previous = xp;
          return SeasonXpEntry.fromRow(row, rank);
        })(),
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

  static const _columns = 'team_id,total_xp,current_shield,'
      'weighted_challenges_count,'
      'team:teams!inner(id,name,logo_url,governorate,sport_type,is_active,is_official)';
  static const leadersLimit = 50;

  Future<SeasonXpBoardData> load({
    required String governorate,
    required String sport,
    required Set<String> ownIds,
  }) async {
    final db = Supabase.instance.client;
    final season = await db
        .from('competition_seasons')
        .select('id,year_number')
        .eq('status', 'active')
        .order('starts_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (season == null) {
      return (
        year: null,
        leaders: const <SeasonXpEntry>[],
        ownTeams: const <SeasonXpEntry>[],
        hasTeam: ownIds.isNotEmpty,
      );
    }

    final seasonId = season['id'] as String;
    final year = (season['year_number'] as num?)?.toInt();
    PostgrestFilterBuilder<PostgrestList> query() {
      var q = db.from('team_season_progress').select(_columns)
          .eq('season_id', seasonId)
          .eq('team.is_active', true)
          .eq('team.is_official', true);
      if (governorate.toLowerCase() != 'all' && governorate.trim().isNotEmpty) {
        q = q.ilike('team.governorate', governorate.trim());
      }
      if (sport.toLowerCase() != 'all' && sport.trim().isNotEmpty) {
        q = q.ilike('team.sport_type', sport.trim());
      }
      return q;
    }

    final rows = await query()
        .gt('total_xp', 0)
        .order('total_xp', ascending: false)
        .order('team_id')
        .limit(leadersLimit);
    final leaders = SeasonXpEntry.ranked(rows);
    final byId = {for (final item in leaders) item.id: item};

    final ownTeams = <SeasonXpEntry>[];
    if (ownIds.isNotEmpty) {
      final mine = await query().inFilter('team_id', ownIds.toList())
          .order('total_xp', ascending: false).order('team_id');
      for (final row in mine) {
        final id = row['team_id'] as String;
        if (byId.containsKey(id)) {
          ownTeams.add(byId[id]!);
          continue;
        }
        final xp = row['total_xp'] as num;
        final rank = xp > 0
            ? 1 + (await query().gt('total_xp', xp).limit(1)
                .count(CountOption.exact)).count
            : null;
        ownTeams.add(SeasonXpEntry.fromRow(row, rank));
      }
    }
    return (year: year, leaders: leaders, ownTeams: ownTeams, hasTeam: ownIds.isNotEmpty);
  }
}
