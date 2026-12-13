import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../services/facility_onboarding_service.dart';

/// Modal bottom sheet prompting the owner to upgrade their subscription
/// when they reach the maximum allowed stadiums.
class FacilityUpgradeBottomSheet extends StatelessWidget {
  final bool isAr;
  final UserModel user;

  const FacilityUpgradeBottomSheet({
    super.key,
    required this.isAr,
    required this.user,
  });

  /// Static helper to display the upgrade bottom sheet safely.
  static Future<void> show(
    BuildContext context, {
    required bool isAr,
    required UserModel user,
  }) async {
    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => FacilityUpgradeBottomSheet(isAr: isAr, user: user),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(VSPRadius.xl),
          topRight: Radius.circular(VSPRadius.xl),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        MediaQuery.of(context).padding.bottom > 0
            ? MediaQuery.of(context).padding.bottom + 16
            : 36,
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          // ─── Handle Bar ───
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: VSPColors.divider,
              borderRadius: BorderRadius.circular(VspCorner.track),
            ),
          ),
          const SizedBox(height: VSPSpacing.xl),

          // ─── Icon ───
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: VSPColors.accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(color: VSPColors.accent, width: 1.5),
            ),
            child: const Icon(Iconsax.crown_copy, color: VSPColors.accent, size: 32),
          ),
          const SizedBox(height: VSPSpacing.lg),

          // ─── Title ───
          Text(
            isAr ? 'ترقية الباقة لإضافة ملاعب أخرى' : 'Upgrade Plan to Add More Stadiums',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: VSPSpacing.md),

          // ─── Current Plan Badge ───
          _buildCurrentPlanBadge(isAr, user),
          const SizedBox(height: VSPSpacing.md),

          // ─── Description ───
          Builder(
            builder: (context) {
              final int currentMax = user.maxStadiums;
              return Text(
                isAr
                    ? 'باقتك الحالية تتيح تشغيل حتى $currentMax ${currentMax == 1 ? 'ملعب واحد فقط' : 'ملاعب'}.\n\nللإضافة والتوسع حتى 3 ملاعب كاملة، يرجى الترقية للباقة الاحترافية.'
                    : 'Your current plan allows operating up to $currentMax ${currentMax == 1 ? 'stadium only' : 'stadiums'}.\n\nTo operate up to 3 full stadiums, please upgrade to the Pro Plan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VspTypeSize.bodySmall,
                  height: 1.5,
                ),
              );
            },
          ),
          const SizedBox(height: VSPSpacing.xl),

          // ─── What you get ───
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(VspSpace.inset),
            decoration: BoxDecoration(
              color: VSPColors.accent.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(VSPRadius.md),
              border: Border.all(color: VSPColors.accent.withValues(alpha: 0.25)),
            ),
            child: Column(
              children: [
                _FeatureRow(
                  icon: Iconsax.buildings_copy,
                  text: isAr ? 'إضافة وتشغيل حتى 3 ملاعب كاملة' : 'Operate up to 3 full stadiums',
                ),
                const SizedBox(height: VSPSpacing.sm),
                _FeatureRow(
                  icon: Iconsax.chart_1_copy,
                  text: isAr
                      ? 'أولوية الظهور في نتائج البحث للاعبين'
                      : 'Priority search boost in governorate results',
                ),
                const SizedBox(height: VSPSpacing.sm),
                _FeatureRow(
                  icon: Iconsax.headphones_copy,
                  text: isAr
                      ? 'دعم فني وأولوية تشغيلية على مدار الساعة'
                      : '24/7 Priority owner support',
                ),
              ],
            ),
          ),
          const SizedBox(height: VSPSpacing.xxl),

          // ─── Continue Button (Subscriptions removed) ───
          PrimaryButton(
            text: isAr ? 'حسناً' : 'OK',
            color: VSPColors.proAccent,
            textColor: Colors.black,
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: VSPSpacing.md),

          // ─── Cancel ───
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                isAr ? 'ليس الآن' : 'Not now',
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.body),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildCurrentPlanBadge(bool isAr, UserModel user) {
    final bool isTrial = user.isInActiveTrial;
    final int daysRemaining = FacilityOnboardingService.getTrialDaysRemaining(user);
    final String planLabel = FacilityOnboardingService.getPlanLabel(
      user: user,
      isArabic: isAr,
    );

    final String daysText = isTrial
        ? (isAr
            ? 'متبقي $daysRemaining يوم من الفترة المجانية'
            : '$daysRemaining days remaining in free trial')
        : '';

    return Column(
      children: [
        Text(
          isAr ? 'باقتك الحالية' : 'Current Plan',
          style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
        ),
        const SizedBox(height: VSPSpacing.xs),
        Text(
          planLabel,
          style: const TextStyle(
            color: VSPColors.accent,
            fontSize: VspTypeSize.body,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (daysText.isNotEmpty) ...[
          const SizedBox(height: VspSpace.hairline),
          Text(
            daysText,
            style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
          ),
        ],
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: VSPColors.proAccent, size: 16),
        const SizedBox(width: VspSpace.compact),
        Expanded(
          child: Text(text, style: const TextStyle(color: VSPColors.textPrimary, fontSize: VspTypeSize.label)),
        ),
      ],
    );
  }
}
