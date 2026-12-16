import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';

/// Section showing the team roster (confirmed captain and active members) with addition/removal controls.
class TeamMembersSection extends StatelessWidget {
  final Team? team;
  final UserModel? captainUser;
  final List<UserModel> teamMembers;
  final bool isLoadingMembers;
  final bool isCaptain;
  final bool isArabic;
  final VoidCallback onAddMember;
  final void Function(UserModel member) onRemoveMember;

  const TeamMembersSection({
    super.key,
    required this.team,
    required this.captainUser,
    required this.teamMembers,
    required this.isLoadingMembers,
    required this.isCaptain,
    required this.isArabic,
    required this.onAddMember,
    required this.onRemoveMember,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final totalCount = team?.rosterCount ?? 1 + teamMembers.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(
              l10n.teamMembersHeader(totalCount, Team.membershipCapacity),
              style: Theme.of(context).textTheme.bodyMedium,
            )),
            if (isCaptain && totalCount < (Team.membershipCapacity))
              TextButton.icon(
                onPressed: onAddMember,
                icon: const Icon(Iconsax.add_circle_copy, size: 16, color: VSPColors.textSecondary),
                label: Text(
                  l10n.addMember,
                  style: const TextStyle(color: VSPColors.textPrimary, fontSize: VspTypeSize.label, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        const SizedBox(height: VSPSpacing.sm),
        if (isLoadingMembers)
          const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: VSPColors.accent),
            ),
          )
        else
          Column(children: [
            if (team == null || team!.captainId.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Iconsax.user_copy),
                title: Text(team?.captainName ?? captainUser?.name ?? ''),
                subtitle: Text(isArabic ? 'كابتن الفريق' : 'Captain'),
              )
            else
              Text(isArabic ? 'تعذّر تأكيد كابتن الفريق' : 'Captain could not be confirmed'),
            if (team != null &&
                totalCount > teamMembers.length + (team!.captainId.isEmpty ? 0 : 1))
              Padding(padding: const EdgeInsets.symmetric(vertical: VSPSpacing.sm), child: Text(isArabic ? 'تعذر عرض بعض بيانات الأعضاء' : 'Some roster details are unavailable', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: VSPColors.textSecondary))),
            for (final member in teamMembers)
              ListTile(
                leading: const Icon(Iconsax.user_copy),
                contentPadding: EdgeInsets.zero,
                title: Text(member.name ?? (isArabic ? 'لاعب' : 'Player')),
                trailing: isCaptain ? IconButton(
                  tooltip: isArabic ? 'إزالة اللاعب' : 'Remove player',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => onRemoveMember(member),
                ) : null,
              ),
          ]),
      ],
    );
  }
}
