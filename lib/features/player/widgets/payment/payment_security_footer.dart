import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../shared/widgets/primary_button.dart';

/// Footer section displaying the encryption security guarantee, progress indicator, and payment CTA button.
class PaymentSecurityFooter extends StatelessWidget {
  final bool isLoading;
  final bool isAwaitingWebhook;
  final bool isArabic;
  final bool canProceed;
  final double? totalAmount;
  final VoidCallback onProceed;

  const PaymentSecurityFooter({
    super.key,
    required this.isLoading,
    required this.isAwaitingWebhook,
    required this.isArabic,
    required this.canProceed,
    this.totalAmount,
    required this.onProceed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (isLoading || isAwaitingWebhook) ...[
          const SizedBox(height: VspSpace.compact),
          const CircularProgressIndicator(
            color: VSPColors.accent,
            strokeWidth: 3,
          ),
          const SizedBox(height: VSPSpacing.lg),
          Text(
            isArabic ? 'جاري إصدار وتأكيد تذكرة الحجز... ' : 'Issuing your booking ticket... ',
            style: const TextStyle(
              color: Colors.white,
              fontSize: VspTypeSize.body,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: VspSpace.tight),
          Text(
            isArabic ? 'لحظات وننقلك لتفاصيل الحجز' : 'Redirecting in a moment...',
            style: const TextStyle(
              color: VSPColors.textSecondary,
              fontSize: VspTypeSize.label,
            ),
          ),
          const SizedBox(height: VspSpace.compact),
        ] else ...[
          const Icon(Iconsax.lock_copy, color: VSPColors.textSecondary, size: 16),
          const SizedBox(height: VspSpace.tight),
          Text(
            isArabic
                ? 'جميع المعاملات تشفير آمن 100% ومحمية بواسطة بوابة الدفع المعتمدة.'
                : '100% secure encrypted payment via licensed Payment Gateway.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label, height: 1.4),
          ),
        ],
        const SizedBox(height: VSPSpacing.xl),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: PrimaryButton(
            text: isArabic
                ? (totalAmount != null
                    ? 'الانتقال للدفع الآمن • ${totalAmount!.toStringAsFixed(1)} ج.م'
                    : 'الانتقال للدفع الآمن')
                : (totalAmount != null
                    ? 'Proceed to Checkout • ${totalAmount!.toStringAsFixed(1)} EGP'
                    : 'Proceed to Secure Checkout'),
            isLoading: isLoading || isAwaitingWebhook,
            onPressed: canProceed ? onProceed : null,
          ),
        ),
        const SizedBox(height: VSPSpacing.xl),
      ],
    );
  }
}
