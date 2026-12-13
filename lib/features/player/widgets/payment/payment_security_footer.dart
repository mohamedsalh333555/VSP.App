import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';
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
          const SizedBox(height: VspSpace.compact),
        ] else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Iconsax.lock_copy, color: VSPColors.textSecondary, size: 16),
              const SizedBox(width: VSPSpacing.xs),
              Flexible(
                child: Text(
                  isArabic ? 'الدفع عبر Paymob' : 'Payment via Paymob',
                  style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: VSPSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: PrimaryButton(
            text: isArabic
                ? (totalAmount != null
                    ? 'ادفع • ${VSPFinancialFormatter.formatCurrency(totalAmount!, isArabic: true)}'
                    : 'الانتقال للدفع الآمن')
                : (totalAmount != null
                    ? 'Pay • ${VSPFinancialFormatter.formatCurrency(totalAmount!, isArabic: false)}'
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
