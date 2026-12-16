import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/models/user_model.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/widgets/shimmer_image.dart';
import '../../../data/models.dart';

/// A draft list of proposed invitees, not confirmed members.
class CreateTeamMembersSection extends StatelessWidget {
  final List<UserModel> members;
  final VoidCallback onAddMember;
  final ValueChanged<UserModel> onRemoveMember;

  const CreateTeamMembersSection({
    super.key,
    required this.members,
    required this.onAddMember,
    required this.onRemoveMember,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: VSPSpacing.md,
          children: [
            Text(
              isArabic ? 'الدعوات المختارة: ${members.length}' : 'Selected invitations: ${members.length}',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            TextButton.icon(
              onPressed: members.length >= Team.membershipCapacity - 1 ? null : onAddMember,
              icon: const Icon(Iconsax.add_circle_copy, size: 18),
              label: Text(isArabic ? 'اختار لاعب' : 'Choose player'),
            ),
          ],
        ),
        Text(
          isArabic ? 'الفريق بيبدأ بالكابتن. اللاعب بيتحسب عضو بعد ما يقبل الدعوة.'
                   : 'The team starts with its captain. Players count toward the roster after accepting.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: VSPColors.textSecondary),
        ),
        const SizedBox(height: VSPSpacing.sm),
        if (members.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: VSPSpacing.xl),
            decoration: BoxDecoration(
              color: VSPColors.surface,
              borderRadius: BorderRadius.circular(VSPRadius.lg),
              border: Border.all(color: VSPColors.divider),
            ),
            child: Column(
              children: [
                Icon(
                  Iconsax.user_add_copy,
                  color: VSPColors.textSecondary.withValues(alpha: 0.1),
                  size: 40,
                ),
                const SizedBox(height: VSPSpacing.md),
                Text(
                  isArabic ? 'مفيش دعوات مختارة لسه' : 'No invitations selected yet',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: VSPColors.textSecondary.withValues(alpha: 0.3),
                      ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(VSPSpacing.sm),
            decoration: BoxDecoration(
              color: VSPColors.surface,
              borderRadius: BorderRadius.circular(VSPRadius.lg),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: members.map((member) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  decoration: BoxDecoration(
                    color: VSPColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(VSPRadius.full),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ShimmerImage(
                        imageUrl: member.profileImageUrl ?? '',
                        width: 28,
                        height: 28,
                        borderRadius: VSPRadius.full,
                      ),
                      const SizedBox(width: VSPSpacing.sm),
                      Flexible(
                        child: Text(
                          member.name ?? (isArabic ? 'لاعب' : 'Player'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                      const SizedBox(width: VSPSpacing.xs),
                      GestureDetector(
                        onTap: () => onRemoveMember(member),
                        child: const Padding(
                          padding: EdgeInsets.all(VSPSpacing.xs),
                          child: Icon(
                            Iconsax.close_circle_copy,
                            size: 14,
                            color: VSPColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}
