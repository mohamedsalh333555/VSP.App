import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/team_repository.dart';
import '../../../../core/services/team_logo_upload.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../player/widgets/add_player_sheet.dart';
import 'team_management_service.dart';

/// Business-logic mixin for [MyTeamScreen], keeping the screen widget thin.
///
/// Manages team create/update/member-add/member-remove flows and delegates
/// repository & storage calls through their respective services.
mixin MyTeamController<T extends StatefulWidget> on State<T> {
  // ── State that the mixin owns ─────────────────────────────────────────────
  List<UserModel> get teamMembers;
  Team? get localTeam;
  bool get isSaving;
  set isSavingValue(bool v);
  void refreshTeamMembers(UserModel user);

  // ── Add player ────────────────────────────────────────────────────────────
  void showAddPlayerSheet(Team? currentTeam) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddPlayerSheet(
        invitationMode: currentTeam != null,
        requiredGovernorate: currentTeam?.governorate ?? auth.userModel?.governorate?.trim(),
        existingMemberUids: [
          if (auth.currentUser?.uid case final uid?) uid,
          ...?currentTeam?.memberUids,
          ...teamMembers.map((m) => m.uid),
        ],
        onPlayerAdded: (UserModel user) => _onPlayerAdded(currentTeam, user),
      ),
    );
  }

  Future<void> _onPlayerAdded(Team? currentTeam, UserModel user) async {
    if (currentTeam != null) {
      final auth = context.read<AuthProvider>();
      final account = auth.currentUser?.uid;
      if (!TeamManagementService.isConfirmedCaptain(currentTeam, account) ||
          currentTeam.rosterCount >= Team.membershipCapacity) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      final ar = Localizations.localeOf(context).languageCode == 'ar';
      try {
        final repository = context.read<TeamRepository?>() ?? TeamRepository();
        await repository.invitePlayerToTeam(currentTeam.id, user.uid);
        if (!mounted || auth.currentUser?.uid != account) return;
        messenger.showSnackBar(SnackBar(
          content: Text(ar ? 'الدعوة مستنية موافقة اللاعب.' : 'Invitation is waiting for the player.'),
          backgroundColor: VSPColors.surface,
        ));
      } catch (_) {
        if (!mounted || auth.currentUser?.uid != account) return;
        messenger.showSnackBar(SnackBar(
          content: Text(ar ? 'مقدرناش نأكد إرسال الدعوة.' : 'Could not confirm the invitation.'),
          backgroundColor: VSPColors.error,
        ));
      }
    } else if (mounted && teamMembers.length < Team.membershipCapacity - 1 &&
        !teamMembers.any((m) => m.uid == user.uid)) {
      setState(() => teamMembers.add(user));
    }
  }

  // ── Create team ───────────────────────────────────────────────────────────
  Future<void> handleCreateTeam(UserModel? user) async {
    final l10n = AppLocalizations.of(context)!;
    final teamName = teamNameText;
    if (teamName.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.enterTeamNameError), backgroundColor: VSPColors.error));
      return;
    }
    if (user == null) return;

    isSavingValue = true;
    setState(() {});
    try {
      final logoUrl = await _uploadLogoIfSelected(user.uid);
      final payload = TeamManagementService.buildCreateTeamPayload(
        name: teamName,
        sportType: selectedSport,
        user: user,
        logoUrl: logoUrl,
        members: teamMembers,
      );

      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      if (auth.currentUser?.uid != user.uid) return;
      final repository = context.read<TeamRepository?>() ?? TeamRepository();
      final formation = await repository.createPlayerTeamWithInvitations(payload);
      if (!mounted || auth.currentUser?.uid != user.uid) return;
      await reloadTeam();
      if (mounted && auth.currentUser?.uid == user.uid) {
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        final message = formation.unsentInvitations > 0
            ? (ar ? 'الفريق اتعمل، وفيه دعوات ما اتأكدش إرسالها.'
                  : 'Team created. Some invitations could not be confirmed.')
            : formation.pendingInvitations > 0
                ? (ar ? 'الفريق اتعمل والدعوات مستنية الموافقة.'
                      : 'Team created. Invitations are waiting for acceptance.')
                : l10n.teamCreatedSuccess;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message, style: const TextStyle(color: Colors.black)), backgroundColor: VSPColors.accent),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.errorOccurred(e.toString())), backgroundColor: VSPColors.error));
      }
    } finally {
      if (mounted) {
        isSavingValue = false;
        setState(() {});
      }
    }
  }

  // ── Update team ───────────────────────────────────────────────────────────
  Future<void> handleUpdateTeam(Team team) async {
    final l10n = AppLocalizations.of(context)!;
    isSavingValue = true;
    setState(() {});
    try {
      final auth = context.read<AuthProvider>();
      final userId = auth.currentUser?.uid;
      if (userId == null ||
          !TeamManagementService.isConfirmedCaptain(team, userId)) {
        return;
      }
      final logoUrl = await _uploadLogoIfSelected(userId);
      if (!mounted || auth.currentUser?.uid != userId) return;

      final payload = TeamManagementService.buildUpdateTeamPayload(
        name: teamNameText,
        sportType: selectedSport,
        existingTeam: team,
        logoUrl: logoUrl,
      );

      final repository = context.read<TeamRepository?>() ?? TeamRepository();
      final saved = await repository.updateTeam(team.id, payload);
      if (!saved) throw StateError('Team update was not accepted');

      if (!mounted || auth.currentUser?.uid != userId) return;
      await reloadTeam();
      if (!mounted || auth.currentUser?.uid != userId) return;
      if (logoUrl != null &&
          (localTeam?.id != team.id || localTeam?.logoUrl != logoUrl)) {
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ar
              ? 'ما قدرناش نتأكد إن اللوجو الجديد ظهر. حدّث بيانات الفريق.'
              : 'Could not confirm the new logo is visible. Refresh your team.'),
        ));
        return;
      }
      clearSelectedLogo();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(l10n.teamUpdatedSuccess, style: const TextStyle(color: Colors.black)),
        backgroundColor: VSPColors.accent,
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.errorOccurred(e.toString())), backgroundColor: VSPColors.error));
      }
    } finally {
      if (mounted) {
        isSavingValue = false;
        setState(() {});
      }
    }
  }

  // ── Required overrides ────────────────────────────────────────────────────
  String get teamNameText;
  String get selectedSport;
  XFile? get selectedLogo;
  void clearSelectedLogo();
  Future<void> reloadTeam();

  // ── Private helpers ───────────────────────────────────────────────────────
  Future<String?> _uploadLogoIfSelected(String userId) async {
    if (selectedLogo == null) return null;
    return TeamLogoUpload.upload(selectedLogo!, actorId: userId);
  }
}
