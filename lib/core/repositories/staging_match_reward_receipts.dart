import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Private, server-issued reward receipts; local state only records presentation.
class StagingMatchRewardReceipts {
  StagingMatchRewardReceipts(this._client, this.ownerId);

  static StagingMatchRewardReceipts? forCurrentSession() {
    final client = Supabase.instance.client;
    final ownerId = client.auth.currentUser?.id;
    return ownerId == null ? null : StagingMatchRewardReceipts(client, ownerId);
  }

  final SupabaseClient _client;
  final String ownerId;
  final _prefs = SharedPreferencesAsync();

  static const availableRounds = 4;
  static final Set<String> _presenting = {};

  String get _key => 'vsp_staging_confirmed_rewards_seen_$ownerId';

  bool get isCurrentOwner => _client.auth.currentUser?.id == ownerId;

  Future<int> loadRound() async {
    if (!isCurrentOwner) return 0;
    final count = await _client.from('player_avatar_match_rewards').count();
    return isCurrentOwner ? count.clamp(0, availableRounds).toInt() : 0;
  }

  Future<int> loadSeenRound() async =>
      (await _prefs.getInt(_key) ?? 0).clamp(0, availableRounds).toInt();

  /// Only the next unseen cosmetic can be attributed to this specific match.
  Future<int?> nextRoundForBooking(String bookingId) async {
    if (!isCurrentOwner) return null;
    final seen = await loadSeenRound();
    if (seen >= availableRounds) return null;
    final rows = await _client
        .from('player_avatar_match_rewards')
        .select('booking_id')
        .order('awarded_at', ascending: true)
        .order('booking_id', ascending: true)
        .limit(availableRounds);
    if (!isCurrentOwner || seen >= rows.length ||
        rows[seen]['booking_id'] != bookingId) {
      return null;
    }
    return seen + 1;
  }

  Future<bool> present(int round, Future<bool?> Function() reveal) async {
    if (!isCurrentOwner || !_presenting.add(ownerId)) return false;
    try {
      if (await loadSeenRound() >= round || !isCurrentOwner) return false;
      if (await reveal() != true || !isCurrentOwner) return false;
      await _prefs.setInt(_key, round);
      return true;
    } finally {
      _presenting.remove(ownerId);
    }
  }
}
