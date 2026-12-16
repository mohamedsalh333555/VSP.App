import '../../../../core/models/user_model.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../data/models.dart';

/// Pure domain helper for team creation, update payload building, and error formatting.
class TeamManagementService {
  const TeamManagementService._();

  static bool isConfirmedCaptain(Team team, String? userId) =>
      team.captainId.isNotEmpty && userId == team.captainId;

  static Set<String> nonCaptainRosterIds(Team team) => team.memberUids
      .where((id) => id.isNotEmpty && id != team.captainId)
      .toSet();

  /// Builds creation payload for a brand new team.
  static Map<String, dynamic> buildCreateTeamPayload({
    required String name,
    required String sportType,
    required UserModel user,
    String? logoUrl,
    required List<UserModel> members,
  }) {
    final List<String> memberUids = [user.uid, ...members.map((m) => m.uid)];
    final List<String> playerImages = [
      user.profileImageUrl ?? '',
      ...members.map((m) => m.profileImageUrl ?? ''),
    ];

    return {
      'name': name.trim(),
      'sportType': sportType,
      'captainName': user.name ?? 'Captain',
      'captainImageUrl': user.profileImageUrl ?? '',
      'logoUrl': logoUrl ?? '',
      'captainPhone': PhoneUtils.normalize(user.phone ?? ''),
      'memberUids': memberUids,
      'playerImages': playerImages,
      'playersCount': memberUids.length,
      'stadium': 'TBD',
      'date': 'Upcoming',
      'points': 0,
      'wins': 0,
      'championshipsWon': 0,
      'unlockedBadges': <String>[],
      'currentWinningStreak': 0,
    };
  }

  /// Profile edits must not infer, order, or overwrite team membership.
  static Map<String, dynamic> buildUpdateTeamPayload({
    required String name,
    required String sportType,
    required Team existingTeam,
    String? logoUrl,
  }) => {
    'name': name.trim(),
    'sportType': sportType,
    'logoUrl': logoUrl ?? existingTeam.logoUrl,
  };

  /// Formats and localizes team error messages, especially tournament lockout constraints.
  static String formatTeamErrorMessage(dynamic error, {required bool isArabic}) {
    final errStr = error.toString().replaceAll('Exception:', '').trim();
    if (errStr.contains('team_preview_unavailable')) {
      return isArabic ? 'معاينة تسليم الكابتنة مش متاحة. جرّب تاني.'
          : 'Captaincy preview is unavailable. Try again.';
    }
    if (errStr.contains('team_successor_changed')) {
      return isArabic ? 'الكابتن اللي هيتسلّم اتغيّر. راجع الاسم تاني قبل المغادرة.'
          : 'The next captain changed. Review their name again before leaving.';
    }
    if (errStr.contains('team_role_changed')) {
      return isArabic ? 'راجع بيانات الفريق قبل ما تحاول تاني.'
          : 'Refresh your team details before trying again.';
    }
    if (errStr.contains('team_no_eligible_successor')) {
      return isArabic ? 'مفيش عضو مؤهل يستلم الكابتنة دلوقتي. الفريق لسه زي ما هو.'
          : 'No eligible member can take over captaincy yet. Your team is unchanged.';
    }
    if (errStr.contains('team_last_member')) {
      return isArabic ? 'أنت آخر عضو. حذف الفريق له تأكيد منفصل.'
          : 'You are the last member. Deleting the team needs separate confirmation.';
    }
    if (errStr.contains('active_match_or_tournament_error') || errStr.contains('team_in_tournament')) {
      return isArabic
          ? 'لا يمكن إتمام العملية لوجود مباريات قادمة أو بطولة نشطة!'
          : 'Cannot complete operation with upcoming matches or active tournament!';
    }
    return errStr;
  }
}
