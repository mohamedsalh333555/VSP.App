import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models.dart';
import '../../repositories/notification_repository.dart';
import '../../services/logger_service.dart';

/// Coordinator handling team member roster queries, additions, removals, and notifications.
class TeamRosterCoordinator {
  final SupabaseClient? _client;
  final NotificationRepository _notificationRepository;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  TeamRosterCoordinator({
    SupabaseClient? client,
    NotificationRepository? notificationRepository,
  })  : _client = client,
        _notificationRepository = notificationRepository ?? NotificationRepository(client: client);

  Future<List<String>> getTeamMemberUids(String teamId) async {
    final response = await _supabase
        .from('team_members')
        .select('user_id')
        .eq('team_id', teamId);
    return (response as List).map((row) => row['user_id'].toString()).toList();
  }

  Future<List<String>> getTeamPlayerImages(List<String> memberUids) async {
    if (memberUids.isEmpty) return [];
    final response = await _supabase
        .from('user_public_profiles')
        .select('profile_image_url')
        .inFilter('id', memberUids);
    return (response as List)
        .map((row) => row['profile_image_url']?.toString() ?? '')
        .toList();
  }

  /// Fetch list of player profiles (id, name, phone, position) for members of a team
  Future<List<Map<String, String>>> getTeamMemberProfiles(String teamId) async {
    try {
      final memberUids = await getTeamMemberUids(teamId);
      if (memberUids.isEmpty) return [];

      final response = await _supabase.rpc(
        'get_team_member_profiles',
        params: {'p_team_id': teamId},
      );

      return (response as List).map((row) => {
        'uid': row['uid']?.toString() ?? '',
        'name': row['name']?.toString() ?? 'Player',
        'phone': row['phone']?.toString() ?? '',
        'position': row['p_position']?.toString() ?? 'Player',
      }).toList();
    } catch (e) {
      debugPrint('Error getting team member profiles: $e');
      return [];
    }
  }

  Future<void> addMemberToTeam(String teamId, String userId, String imageUrl) async {
    final response = await _supabase.rpc('add_team_member_atomic', params: {'p_team_id': teamId, 'p_user_id': userId});
    if (response is! Map || response['success'] != true) {
      throw Exception(response is Map ? response['error'] ?? 'فشل إضافة اللاعب' : 'فشل إضافة اللاعب');
    }
    await sendJoinNotification(userId);
  }

  Future<({String id, String name})> previewCaptainDeparture(String teamId) async {
    final result = await _supabase.rpc(
      'preview_team_captain_departure', params: {'p_team_id': teamId},
    );
    if (result is! Map || result['success'] != true) {
      throw StateError(result is Map ? result['error']?.toString() ?? 'team_preview_unavailable' : 'team_preview_unavailable');
    }
    final id = result['successor_id']?.toString() ?? '';
    final name = result['successor_name']?.toString().trim() ?? '';
    if (id.isEmpty || name.isEmpty) throw StateError('team_preview_unavailable');
    return (id: id, name: name);
  }

  Future<void> confirmCaptainDeparture(String teamId, String successorId) async {
    final result = await _supabase.rpc('confirm_team_captain_departure', params: {
      'p_team_id': teamId, 'p_expected_successor': successorId,
    });
    if (result is! Map || result['success'] != true) {
      throw StateError(result is Map ? result['error']?.toString() ?? 'team_preview_unavailable' : 'team_preview_unavailable');
    }
  }

  Future<void> removeMemberFromTeam(String teamId, String userId, String imageUrl) async {
    final response = await _supabase.rpc('remove_team_member_atomic', params: {'p_team_id': teamId, 'p_user_id': userId});
    if (response is! Map || response['success'] != true) {
      throw Exception(response is Map ? response['error'] ?? 'تعذر إزالة اللاعب' : 'تعذر إزالة اللاعب');
    }
  }
  Future<void> sendJoinNotification(String userId) async {
    try {
      await _notificationRepository.sendNotification(
        userId,
        AppNotification(
          id: '',
          title: " New Team Transfer!",
          body: "You have been drafted to join a new team. Get ready for the next match!",
          type: "info",
          createdAt: DateTime.now(),
        ),
      );
    } catch (e) {
      debugPrint('Error sending join notification: $e');
    }
  }

  /// نقل شارة الكابتنة ذرياً لعضو آخر مسجل في الفريق
  Future<void> transferCaptaincy(String teamId, String newCaptainId) async {
    final response = await _supabase.rpc('transfer_team_captaincy_atomic', params: {
      'p_team_id': teamId,
      'p_new_captain_id': newCaptainId,
    });
    if (response is! Map || response['success'] != true) {
      throw Exception(response is Map ? response['error'] ?? 'فشل نقل شارة الكابتنة' : 'فشل نقل شارة الكابتنة');
    }
  }

  /// Stream user's membership changes (Composite Primary Key: team_id, user_id)
  Stream<List<Map<String, dynamic>>> streamUserMembership(String userId) {
    return _supabase
        .from('team_members')
        .stream(primaryKey: ['team_id', 'user_id'])
        .eq('user_id', userId)
        .timeout(
          const Duration(seconds: 10),
          onTimeout: (sink) => sink.add([]),
        )
        .handleError((err) {
          VSPLogger.w('Membership realtime stream notice: $err');
        });
  }
}
