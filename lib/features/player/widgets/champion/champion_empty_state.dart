import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';

class ChampionEmptyState extends StatelessWidget {
  final IconData icon;
  final String titleArabic;
  final String titleEnglish;
  final String descriptionArabic;
  final String descriptionEnglish;

  const ChampionEmptyState({
    super.key,
    required this.icon,
    required this.titleArabic,
    required this.titleEnglish,
    this.descriptionArabic = '',
    this.descriptionEnglish = '',
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final description = isArabic ? descriptionArabic : descriptionEnglish;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: VSPColors.surface,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(icon, size: 38, color: VSPColors.textSecondary),
            ),
            const SizedBox(height: VspSpace.roomy),
            Text(
              isArabic ? titleArabic : titleEnglish,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: VspTypeSize.title,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
            if (description.trim().isNotEmpty) ...[
            const SizedBox(height: VSPSpacing.sm),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: VSPColors.textSecondary,
                fontSize: VspTypeSize.label,
                height: 1.55,
              ),
            ),
            ],
          ],
        ),
      ),
    );
  }
}

class ChampionshipsEmptyState extends StatelessWidget {
  final String locationName;
  final bool showReturnButton;
  final VoidCallback? onReturn;

  const ChampionshipsEmptyState({
    super.key,
    required this.locationName,
    this.showReturnButton = false,
    this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Column(
      children: [
        Expanded(
          child: ChampionEmptyState(
            icon: Iconsax.cup_copy,
            titleArabic: 'لا توجد بطولات في $locationName',
            titleEnglish: 'No tournaments in $locationName',
          ),
        ),
        if (showReturnButton && onReturn != null)
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
            child: TextButton(
              onPressed: onReturn,
              child: Text(
                isArabic ? 'العودة لمحافظتي' : 'Return to my location',
                style: const TextStyle(
                  color: VSPColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class TeamsEmptyState extends StatelessWidget {
  const TeamsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const ChampionEmptyState(
      icon: Iconsax.people_copy,
      titleArabic: 'لا توجد فرق حالياً',
      titleEnglish: 'No teams available',

    );
  }
}
