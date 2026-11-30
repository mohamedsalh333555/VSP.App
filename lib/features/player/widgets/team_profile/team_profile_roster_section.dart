import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';

class TeamProfileRosterSection extends StatelessWidget {
  final List<UserModel> members;
  final bool isLoading;

  const TeamProfileRosterSection({
    super.key,
    required this.members,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (isLoading) return const LinearProgressIndicator();
    return Column(children: [
      for (final member in members)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Iconsax.user_copy, color: VSPColors.textSecondary),
          title: Text(member.name ?? (isArabic ? 'لاعب' : 'Player')),
        ),
    ]);
  }
}
