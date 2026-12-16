import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';

class SelectRoleScreen extends StatelessWidget {
  const SelectRoleScreen({super.key});

  void _selectRole(BuildContext context, String role) {
    final authProvider = context.read<AuthProvider>();
    authProvider.setUserType(role);
    // الـ Router هيشوف userType اتحدد ويكمل تلقائياً
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return VSPScaffold(
      backgroundColor: VSPColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.xxl),
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 48),

                    // أيقونة VSP
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: VSPColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(VSPRadius.md),
                        border: Border.all(color: VSPColors.divider, width: 1),
                      ),
                      child: const Icon(
                        Iconsax.cup_copy,
                        color: VSPColors.accent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: VSPSpacing.xxxl),

                    // العنوان
                    Text(
                      isAr ? 'اختر نوع الحساب' : 'Choose account type',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: VSPColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: VspTypeSize.hero,
                          ),
                    ),
                    const SizedBox(height: VspSpace.compact),
                    Text(
                      isAr
                          ? 'اختر نوع حسابك للمتابعة'
                          : 'Choose your account type to continue',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: VSPColors.textSecondary,
                        fontSize: VspTypeSize.subtitle,
                      ),
                    ),
                    const SizedBox(height: 48),

                    // بطاقة لاعب
                    _RoleCard(
                      icon: Iconsax.cup_copy,
                      title: isAr ? 'لاعب' : 'Player',
                      subtitle: isAr
                          ? 'احجز والعب ونافس'
                          : 'Book, play and compete',
                      onTap: () => _selectRole(context, 'player'),
                    ),
                    const SizedBox(height: VSPSpacing.lg),

                    // بطاقة صاحب ملعب
                    _RoleCard(
                      icon: Iconsax.building_3_copy,
                      title: isAr ? 'صاحب ملعب' : 'Stadium Owner',
                      subtitle: isAr
                          ? 'سجّل ملعبك وابدأ استقبال الحجوزات'
                          : 'Register your pitch and start receiving bookings',
                      onTap: () => _selectRole(context, 'owner'),
                    ),

                    const Spacer(),

                    // رابط تسجيل دخول لو عنده حساب تاني
                    Center(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () {
                          context.read<AuthProvider>().signOut();
                          context.go('/login');
                        },
                        child: RichText(
                          textScaler: MediaQuery.textScalerOf(context),
                          text: TextSpan(
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: VSPColors.textSecondary,
                                  fontSize: VspTypeSize.body,
                                ),
                            children: [
                              TextSpan(
                                text: isAr
                                    ? 'لديك حساب آخر؟ '
                                    : 'Have another account? ',
                              ),
                              TextSpan(
                                text: isAr ? 'تسجيل الدخول' : 'Log in',
                                style: const TextStyle(
                                  color: VSPColors.accent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: VSPSpacing.xxxl),
                  ],
                ),
              ),
            ],
          ),
        ),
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          color: VSPColors.surfaceAlt,
          borderRadius: BorderRadius.circular(VSPRadius.card),
          border: Border.all(color: VSPColors.borderLight, width: 1),
        ),
        child: Row(
          children: [
            // أيقونة
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: VSPColors.surfaceAlt,
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(color: VSPColors.divider, width: 1),
              ),
              child: Icon(icon, color: VSPColors.accent, size: 22),
            ),
            const SizedBox(width: VSPSpacing.lg),

            // نص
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
                  const SizedBox(height: VSPSpacing.xs),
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

            // سهم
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
