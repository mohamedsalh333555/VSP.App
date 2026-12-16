import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/team_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/primary_button.dart';
import 'team_management_service.dart';

/// Presentation dialogs for team membership lifecycle actions (leave & delete).
class TeamDialogs {
  const TeamDialogs._();

  /// Displays confirmation dialog for leaving a team.
  static Future<void> showLeaveConfirmation(
    BuildContext context, {
    required Team team,
    required String userId,
    required bool isCaptain,
    required VoidCallback onSavingStarted,
    required VoidCallback onSavingFinished,
  }) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final auth = context.read<AuthProvider>();
    if (auth.currentUser?.uid != userId) return;
    final repository = context.read<TeamRepository?>() ?? TeamRepository();
    ({String id, String name})? successor;
    if (isCaptain) {
      onSavingStarted();
      try {
        successor = await repository.previewCaptainDeparture(team.id);
      } catch (error) {
        if (context.mounted && auth.currentUser?.uid == userId) {
          final message = error is StateError
              ? TeamManagementService.formatTeamErrorMessage(error, isArabic: isArabic)
              : (isArabic ? 'معاينة تسليم الكابتنة مش متاحة. جرّب تاني.' : 'Captaincy preview is unavailable. Try again.');
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        }
        return;
      } finally {
        if (context.mounted) onSavingFinished();
      }
    }
    if (!context.mounted || auth.currentUser?.uid != userId) return;
    final String contentText = isCaptain
        ? (isArabic
            ? 'لو أكدت المغادرة، ${successor!.name} هيتسلّم الكابتنة ومش هتفضل لك صلاحيات الكابتن.'
            : 'If you confirm, ${successor!.name} will take over. You will no longer have captain permissions.')
        : (isArabic
            ? 'هل أنت متأكد من رغبتك في مغادرة هذا الفريق؟'
            : 'Are you sure you want to leave this team?');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: VSPColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.lg)),
        title: Text(
          isCaptain
              ? (isArabic ? 'مغادرة وتسليم الكابتنة' : 'Leave & Transfer Captaincy')
              : (isArabic ? 'مغادرة الفريق' : 'Leave Team'),
          style: const TextStyle(color: VSPColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        content: Text(
          contentText,
          style: const TextStyle(color: VSPColors.textSecondary, height: 1.4),
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md, vertical: VSPSpacing.md),
        actions: [
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  text: isArabic ? 'إلغاء' : 'Cancel',
                  height: 48,
                  color: VSPColors.surfaceAlt,
                  textColor: VSPColors.textPrimary,
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
              const SizedBox(width: VSPSpacing.md),
              Expanded(
                child: PrimaryButton(
                  text: isArabic ? 'تأكيد المغادرة' : 'Confirm Leave',
                  height: 48,
                  color: VSPColors.error,
                  textColor: Colors.white,
                  onPressed: () async {
                    if (!context.mounted || auth.currentUser?.uid != userId) return;
                    Navigator.pop(ctx);
                    onSavingStarted();
                    try {
                      final currentTeams = await repository.getUserTeams(userId);
                      if (!context.mounted || auth.currentUser?.uid != userId) return;
                      final current = currentTeams.where((t) => t.id == team.id).firstOrNull;
                      if (current == null || current.captainId.isEmpty ||
                          TeamManagementService.isConfirmedCaptain(current, userId) != isCaptain) {
                        throw StateError('team_role_changed');
                      }
                      if (current.rosterCount <= 1) {
                        throw StateError('team_last_member');
                      }
                      if (isCaptain) {
                        await repository.confirmCaptainDeparture(team.id, successor!.id);
                      } else {
                        await repository.removeMemberFromTeam(team.id, userId, '');
                      }
                      if (!context.mounted || auth.currentUser?.uid != userId) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(isArabic ? 'تمت مغادرة الفريق.' : 'You left the team.'),
                        backgroundColor: VSPColors.success,
                      ));
                      if (!context.mounted) return;
                      Navigator.pop(context);
                    } catch (e) {
                      if (!context.mounted || auth.currentUser?.uid != userId) return;
                      final displayMsg = TeamManagementService.formatTeamErrorMessage(e, isArabic: isArabic);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(displayMsg), backgroundColor: VSPColors.error),
                      );
                    } finally {
                      if (context.mounted) onSavingFinished();
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Displays confirmation dialog for deleting an entire team.
  static void showDeleteConfirmation(
    BuildContext context, {
    required Team team,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VSPColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.lg)),
        title: Text(l10n.deleteTeam, style: const TextStyle(color: VSPColors.textPrimary, fontWeight: FontWeight.bold)),
        content: Text(l10n.deleteTeamConfirm, style: const TextStyle(color: VSPColors.textSecondary)),
        actionsPadding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md, vertical: VSPSpacing.md),
        actions: [
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  text: l10n.cancel,
                  height: 48,
                  color: VSPColors.surfaceAlt,
                  textColor: VSPColors.textPrimary,
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
              const SizedBox(width: VSPSpacing.md),
              Expanded(
                child: PrimaryButton(
                  text: l10n.delete,
                  height: 48,
                  color: VSPColors.error,
                  textColor: VSPColors.background,
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      final success = await TeamRepository().deleteTeam(team.id);
                      if (!context.mounted) return;
                      if (success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.teamDeletedSuccess), backgroundColor: VSPColors.error),
                        );
                        if (!context.mounted) return;
                        Navigator.pop(context);
                      }
                    } catch (e) {
                      if (!context.mounted) return;
                      final displayMsg = TeamManagementService.formatTeamErrorMessage(e, isArabic: isArabic);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(displayMsg), backgroundColor: VSPColors.error),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
