import 'package:supabase_flutter/supabase_flutter.dart';

import 'staging_match_reward_receipts.dart';

/// Reads and saves only the active account's private character preferences.
class PlayerAvatarRepository {
  PlayerAvatarRepository(this._client);

  factory PlayerAvatarRepository.forSession([SupabaseClient? client]) =>
      PlayerAvatarRepository(client ?? Supabase.instance.client);

  final SupabaseClient _client;

  void ensureOwner(String ownerId) => _ensureSameOwner(ownerId);

  StagingMatchRewardReceipts rewardsFor(String ownerId) =>
      StagingMatchRewardReceipts(_client, ownerId);

  Future<int> loadTeamKit(String ownerId, String teamId) async {
    ensureOwner(ownerId);
    final result = await _client.rpc<int?>(
      'get_team_avatar_kit',
      params: {'p_team_id': teamId},
    );
    ensureOwner(ownerId);
    if (result == null || result < 0 || result > 2) {
      throw StateError('Team kit unavailable.');
    }
    return result;
  }

  Future<int> saveTeamKit(String ownerId, String teamId, int index) async {
    ensureOwner(ownerId);
    final result = await _client.rpc<int>('set_team_avatar_kit', params: {
      'p_team_id': teamId,
      'p_kit_index': index,
    });
    ensureOwner(ownerId);
    if (result != index) throw StateError('Kit was not confirmed.');
    return result;
  }

  static const _table = 'player_avatar_configs';
  static const partKeys = [
    'body', 'face', 'hair', 'skin', 'jersey', 'shorts', 'socks', 'boots',
    'accessory',
  ];
  static const defaultConfiguration = <String, int>{
    'version': 1, 'body': 0, 'face': 0, 'hair': 0, 'skin': 0,
    'jersey': 0, 'shorts': 0, 'socks': 0, 'boots': 0, 'accessory': 0,
  };

  static Map<String, int> decodeConfiguration(Object? raw) {
    if (raw is! Map<Object?, Object?> ||
        raw.length != partKeys.length + 1 ||
        raw['version'] is! int || raw['version'] != 1) {
      throw const FormatException('Invalid player avatar configuration');
    }
    final result = <String, int>{'version': 1};
    for (final part in partKeys) {
      final index = raw[part];
      final highest = part == 'boots' || part == 'accessory' ? 3 : 2;
      if (index is! int || index < 0 || index > highest) {
        throw const FormatException('Invalid player avatar part');
      }
      result[part] = index;
    }
    return Map<String, int>.unmodifiable(result);
  }

  String _requireOwner() {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Sign in to access player avatar');
    return id;
  }

  void _ensureSameOwner(String id) {
    if (_client.auth.currentUser?.id != id) {
      throw StateError('Player avatar session changed');
    }
  }

  Future<Map<String, int>?> load() async {
    final id = _requireOwner();
    final row = await _client.from(_table).select('configuration')
        .eq('user_id', id).maybeSingle();
    _ensureSameOwner(id);
    return row == null ? null : decodeConfiguration(row['configuration']);
  }

  Future<void> save(Map<String, int> configuration) async {
    final id = _requireOwner();
    final validated = decodeConfiguration(configuration);
    await _client.from(_table).upsert({
      'user_id': id,
      'configuration': validated,
    }, onConflict: 'user_id');
    _ensureSameOwner(id);
  }
}
