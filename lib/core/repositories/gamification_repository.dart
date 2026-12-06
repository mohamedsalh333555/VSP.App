import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/logger_service.dart';
import '../../data/models/team_gamification_models.dart';

class GamificationRepository {
  GamificationRepository._();
  static final GamificationRepository instance = GamificationRepository._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<({String monthKey, List<MonthlyRankingEntry> teams})> getMonthlyCompetitiveRanking({
    String? monthKey,
    String? governorate,
    String? sport,
    int limit = 50,
    int offset = 0,
    bool throwOnError = false,
  }) async {
    try {
      final govParam = (governorate == null || governorate == 'All' || governorate.trim().isEmpty)
          ? null
          : governorate.trim();
      final sportParam = (sport == null || sport.trim().isEmpty ||
              sport.trim().toLowerCase() == 'all')
          ? null
          : sport.trim();
      final res = await _db.rpc('get_monthly_league_standings', params: {
        'p_month_key': monthKey,
        'p_governorate': govParam,
        'p_sport': sportParam,
        'p_limit': limit,
        'p_offset': offset,
      });
      if (res is Map && res['teams'] is List) {
        final mk = (res['month_key'] ?? '').toString();
        final list = (res['teams'] as List<dynamic>? ?? [])
            .map((e) => MonthlyRankingEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        return (monthKey: mk, teams: list);
      }
    } catch (e) {
      VSPLogger.w('getMonthlyCompetitiveRanking error: $e');
      if (throwOnError) rethrow;
    }
    if (throwOnError) throw StateError('Invalid monthly ranking response');
    return (monthKey: '', teams: <MonthlyRankingEntry>[]);
  }

  Future<List<MostActiveTeamEntry>> getMostActiveTeamsRanking({
    String? seasonId,
    String? governorate,
    int limit = 50,
    int offset = 0,
    bool throwOnError = false,
  }) async {
    try {
      final govParam = (governorate == null || governorate == 'All' || governorate.trim().isEmpty)
          ? null
          : governorate.trim();
      final res = await _db.rpc('get_most_active_teams_ranking', params: {
        'p_season_id': seasonId,
        'p_governorate': govParam,
        'p_limit': limit,
        'p_offset': offset,
      });
      if (res is Map && res['teams'] is List) {
        return (res['teams'] as List<dynamic>? ?? [])
            .map((e) => MostActiveTeamEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (e) {
      VSPLogger.w('getMostActiveTeamsRanking error: $e');
      if (throwOnError) rethrow;
    }
    if (throwOnError) throw StateError('Invalid activity ranking response');
    return [];
  }

  Future<TeamGamificationProfile?> getTeamGamificationProfile(String teamId) async {
    if (teamId.trim().isEmpty) return null;
    try {
      final res = await _db.rpc('get_team_gamification_profile', params: {
        'p_team_id': teamId,
      });
      if (res is Map && res['success'] == true) {
        return TeamGamificationProfile.fromJson(Map<String, dynamic>.from(res));
      }
    } catch (e) {
      VSPLogger.w('getTeamGamificationProfile error: $e');
    }
    return null;
  }

  Future<({bool isRepeat, int seasonMatches, num winXp, num drawXp, num lossXp})> getChallengeOpponentRepeatStatus({
    required String teamId,
    required String opponentTeamId,
  }) async {
    try {
      final res = await _db.rpc('get_challenge_opponent_repeat_status', params: {
        'p_team_id': teamId,
        'p_opponent_team_id': opponentTeamId,
      });
      if (res is Map) {
        return (
          isRepeat: res['is_repeat'] == true,
          seasonMatches: (res['season_matches'] as num?)?.toInt() ?? 0,
          winXp: (res['win_xp'] as num?) ?? 80,
          drawXp: (res['draw_xp'] as num?) ?? 65,
          lossXp: (res['loss_xp'] as num?) ?? 50,
        );
      }
    } catch (e) {
      VSPLogger.w('getChallengeOpponentRepeatStatus error: $e');
    }
    return (isRepeat: false, seasonMatches: 0, winXp: 80, drawXp: 65, lossXp: 50);
  }

  Future<bool> submitImmortalPlayerSize({
    required String entitlementId,
    required String targetUserId,
    required String jerseySize,
    String? contactPhone,
    String? deliveryAddress,
  }) async {
    final res = await _db.rpc('submit_immortal_player_size', params: {
      'p_entitlement_id': entitlementId,
      'p_target_user_id': targetUserId,
      'p_jersey_size': jerseySize,
      'p_contact_phone': contactPhone,
      'p_delivery_address': deliveryAddress,
    });
    return res is Map && res['success'] == true;
  }

  Future<Map<String, dynamic>> bookStadiumWithMonthlyAward({
    required String awardId,
    required String stadiumId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    final res = await _db.rpc('book_stadium_with_monthly_award_atomic', params: {
      'p_award_id': awardId,
      'p_stadium_id': stadiumId,
      'p_start_time': startTime.toUtc().toIso8601String(),
      'p_end_time': endTime.toUtc().toIso8601String(),
    });
    if (res is Map) return Map<String, dynamic>.from(res);
    return {'success': false, 'error': 'UNKNOWN_ERROR'};
  }

  Future<List<StrongestTeamEvent>> getStrongestTeamEvents({
    String? governorate,
    bool throwOnError = false,
  }) async {
    Future<List<StrongestTeamEvent>> read({required bool includeCount}) async {
      final confirmedCount = includeCount ? 'confirmed_team_count,' : '';
      var query = _db.from('strongest_team_events').select('''
        *,
        $confirmedCount
        strongest_team_tests(*),
        strongest_team_participants(*, teams(id, name, logo_url, governorate)),
        strongest_team_scores(*)
      ''').neq('status', 'draft');

      if (governorate != null &&
          governorate != 'All' && governorate.trim().isNotEmpty) {
        query = query.ilike('governorate', governorate.trim());
      }
      final data = await query.order('event_date', ascending: false);
      return data.map((e) => StrongestTeamEvent.fromJson(e)).toList();
    }

    try {
      try {
        return await read(includeCount: true);
      } on PostgrestException catch (e) {
        final missingCount = (e.code == '42703' || e.code == 'PGRST204') &&
            e.message.contains('confirmed_team_count');
        if (!missingCount) rethrow;
        // Pre-migration demo servers can still render events. Capacity stays
        // unverified, so the shared screen never enables a registration CTA.
        return await read(includeCount: false);
      }
    } catch (e) {
      VSPLogger.w('getStrongestTeamEvents error: $e');
      if (throwOnError) rethrow;
      return [];
    }
  }

  Future<Map<String, dynamic>> joinStrongestTeamEvent({
    required String eventId,
    required String teamId,
    required List<String> selectedPlayerIds,
    required String goalkeeperUserId,
  }) async {
    final res = await _db.rpc('join_strongest_team_event_atomic', params: {
      'p_event_id': eventId,
      'p_team_id': teamId,
      'p_selected_player_ids': selectedPlayerIds,
      'p_goalkeeper_user_id': goalkeeperUserId,
    });
    if (res is Map) return Map<String, dynamic>.from(res);
    return {'success': false, 'error': 'UNKNOWN_ERROR'};
  }

  Future<bool> isStrongestTeamOrderPaid(String orderReference) async {
    try {
      final row = await _db
          .from('strongest_team_orders')
          .select('payment_status')
          .eq('order_reference', orderReference)
          .maybeSingle();
      return row?['payment_status'] == 'paid';
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getBimonthlyRankingPreview({
    String? governorate,
    List<String>? monthKeys,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final govParam = (governorate == null || governorate == 'All' || governorate.trim().isEmpty)
          ? null
          : governorate.trim();
      final res = await _db.rpc('get_bimonthly_ranking_preview', params: {
        'p_governorate': govParam,
        'p_month_keys': monthKeys,
        'p_limit': limit,
        'p_offset': offset,
      });
      if (res is Map) return Map<String, dynamic>.from(res);
    } catch (e) {
      VSPLogger.w('getBimonthlyRankingPreview error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>> redeemCompetitiveFreeHour({
    required String entitlementId,
    required String stadiumId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    try {
      final res = await _db.rpc('redeem_competitive_free_hour_atomic', params: {
        'p_entitlement_id': entitlementId,
        'p_stadium_id': stadiumId,
        'p_start_time': startTime.toUtc().toIso8601String(),
        'p_end_time': endTime.toUtc().toIso8601String(),
      });
      if (res is Map) return Map<String, dynamic>.from(res);
    } catch (e) {
      VSPLogger.w('redeemCompetitiveFreeHour error: $e');
    }
    return {'success': false, 'error': 'UNKNOWN_ERROR'};
  }
}
