import '../../../../core/utils/vsp_launcher_utils.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/primary_button.dart';

/// Action buttons for managing team lifecycle: creating, saving changes, deleting, or leaving.
class TeamActionButtons extends StatelessWidget {
  final Team? team;
  final bool isCaptain;
  final bool isSaving;
  final bool hasEdits;
  final bool hasOtherMembers;
  final VoidCallback onCreateTeam;
  final VoidCallback onUpdateTeam;
  final VoidCallback onDeleteTeam;
  final VoidCallback onLeaveTeam;

  const TeamActionButtons({
    super.key,
    required this.team,
    required this.isCaptain,
    required this.isSaving,
    this.hasEdits = true,
    required this.hasOtherMembers,
    required this.onCreateTeam,
    required this.onUpdateTeam,
    required this.onDeleteTeam,
    required this.onLeaveTeam,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (team == null) {
      return SizedBox(
        width: double.infinity,
        child: PrimaryButton(
          text: l10n.createTeam,
          isLoading: isSaving,
          onPressed: isSaving ? null : onCreateTeam,
        ),
      );
    }

    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isCaptain && hasEdits) ...[
          PrimaryButton(
            text: l10n.saveChanges,
            isLoading: isSaving,
            onPressed: isSaving ? null : onUpdateTeam,
          ),
          const SizedBox(height: VSPSpacing.sm),
        ],
        if (isCaptain && team!.rosterCount < Team.membershipCapacity)
          OutlinedButton.icon(
            onPressed: () async {
              final message = 'انضم لتشكيلة فريقي (${team!.name}) على تطبيق VSP عشان نلعب دوريات ومباريات مع بعض! حمل التطبيق من هنا: https://vsp.app';
              await VSPLauncherUtils.openWhatsApp(context, phone: '', message: message);
            },
            icon: const Icon(Iconsax.messages_3_copy, size: 18),
            label: Text(ar ? 'دعوة عبر واتساب' : 'Invite via WhatsApp'),
          ),
        ExpansionTile(
          key: const ValueKey('manage-team-sensitive-actions'),
          tilePadding: EdgeInsets.zero,
          leading: const Icon(Icons.settings_outlined),
          title: Text(isCaptain
              ? (ar ? 'الحذف والمغادرة' : 'Delete and leave')
              : (ar ? 'خيارات المغادرة' : 'Leaving the team')),
          children: [
            if (isCaptain)
              TextButton(
                onPressed: isSaving ? null : onDeleteTeam,
                child: Text(l10n.deleteTeam,
                    style: const TextStyle(color: VSPColors.error)),
              ),
            if (!isCaptain || hasOtherMembers)
              TextButton(
                onPressed: isSaving ? null : onLeaveTeam,
                child: Text(ar
                    ? (isCaptain ? 'تسليم الكابتنة ومغادرة الفريق' : 'مغادرة الفريق')
                    : (isCaptain ? 'Transfer captaincy and leave' : 'Leave team'),
                    style: const TextStyle(color: VSPColors.error)),
              ),
          ],
        ),
      ],
    );
  }
}
