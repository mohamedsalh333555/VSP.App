import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../l10n/app_localizations.dart';

class LoginFooter extends StatelessWidget {
  const LoginFooter({super.key});

  void _showRoleSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const SingleChildScrollView(child: _RoleSelectionSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: VspSpace.hairline,
        children: [
          Text(
            AppLocalizations.of(context)!.dontHaveAccount,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: VSPColors.textSecondary,
              fontSize: VspTypeSize.body,
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            onPressed: () => _showRoleSheet(context),
            child: Text(
              AppLocalizations.of(context)!.signUp,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: VSPColors.accent,
                fontWeight: FontWeight.bold,
                fontSize: VspTypeSize.body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleSelectionSheet extends StatelessWidget {
  const _RoleSelectionSheet();

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      decoration: const BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(VSPRadius.bottomSheet),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: VSPColors.textMuted,
              borderRadius: BorderRadius.circular(VSPRadius.full),
            ),
          ),
          const SizedBox(height: 28),

          // Title
          Text(
            AppLocalizations.of(context)!.createNewAccount,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: VSPColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: VspTypeSize.headline,
            ),
          ),
          const SizedBox(height: VSPSpacing.sm),
          Text(
            isAr
                ? 'اختر نوع حسابك للمتابعة'
                : 'Choose your account type to continue',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: VSPColors.textSecondary,
              fontSize: VspTypeSize.body,
            ),
          ),
          const SizedBox(height: 28),

          // زر لاعب
          _RoleCard(
            icon: Iconsax.cup_copy,
            title: isAr ? 'لاعب' : 'Player',
            subtitle: isAr ? 'احجز والعب ونافس' : 'Book, play and compete',
            onTap: () {
              Navigator.pop(context);
              context.push('/create-account-player');
            },
          ),
          const SizedBox(height: VSPSpacing.md),

          // زر صاحب ملعب
          _RoleCard(
            icon: Iconsax.building_3_copy,
            title: isAr ? 'صاحب ملعب' : 'Stadium Owner',
            subtitle: isAr
                ? 'سجّل ملعبك وابدأ استقبال الحجوزات'
                : 'Register your pitch and start receiving bookings',
            onTap: () {
              Navigator.pop(context);
              context.push('/create-account-owner');
            },
          ),
          const SizedBox(height: VSPSpacing.sm),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: VSPColors.surfaceAlt,
          borderRadius: BorderRadius.circular(VSPRadius.card),
          border: Border.all(color: VSPColors.borderLight, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: VSPColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(
                  color: VSPColors.borderAccent.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Center(
                child: Icon(icon, color: VSPColors.accent, size: 22),
              ),
            ),
            const SizedBox(width: VSPSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: VSPColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: VspTypeSize.title,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: VSPColors.textSecondary,
                      fontSize: VspTypeSize.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Iconsax.arrow_right_3_copy,
              color: VSPColors.textMuted,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
