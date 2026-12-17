import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';

/// Section showing the team roster (confirmed captain and active members) without editing another player’s membership.
class TeamMembersSection extends StatelessWidget {
  final Team? team;
  final UserModel? captainUser;
  final List<UserModel> teamMembers;
  final bool isLoadingMembers;
  final bool isArabic;

  const TeamMembersSection({
    super.key,
    required this.team,
    required this.captainUser,
    required this.teamMembers,
    required this.isLoadingMembers,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final totalCount = team?.rosterCount ?? 1 + teamMembers.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                title: Text(team?.captainName ?? captainUser?.name ?? '', style: textTheme.bodyLarge),
                subtitle: Text(isArabic ? 'كابتن الفريق' : 'Captain', style: textTheme.bodySmall),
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
                title: Text(member.name ?? (isArabic ? 'لاعب' : 'Player'), style: textTheme.bodyLarge),
              ),
          ]),
      ],
    );
  }
}
