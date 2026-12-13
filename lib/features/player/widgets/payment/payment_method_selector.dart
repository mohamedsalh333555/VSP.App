import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';

/// كارت موحد لعرض وسائل الدفع الإلكتروني المعتمدة (فيزا، ماستركارد، ميزة، ومحافظ الهاتف)
/// بتصميم نظام VSP (فحمي وأخضر نيون فقط) بدون تكرار أو تشتيت للعميل
class PaymentMethodSelector extends StatelessWidget {
  final String? selectedMethod;
  final bool isArabic;
  final ValueChanged<String>? onMethodChanged;

  const PaymentMethodSelector({
    super.key,
    this.selectedMethod,
    required this.isArabic,
    this.onMethodChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.lg),
      decoration: BoxDecoration(
        color: VSPColors.surface, // #18181B الفحمي
        borderRadius: BorderRadius.circular(VSPRadius.card),
        border: Border.all(
          color: VSPColors.divider,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic ? 'وسائل الدفع' : 'Payment methods',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: VspSpace.inset),

          // ── 1. البطاقات البنكية وكروت ميزة ──
          _buildMethodItem(
            icon: Iconsax.card_copy,
            title: isArabic ? 'البطاقات البنكية وكارت ميزة' : 'Bank Cards & Meeza',
            subtitle: isArabic
                ? 'فيزا، ماستركارد، ميزة'
                : 'Visa, Mastercard & Meeza Debit/Credit Cards',
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: VSPColors.divider, height: 1, thickness: 1),
          ),

          // ── 2. المحافظ الإلكترونية الذكية ──
          _buildMethodItem(
            icon: Iconsax.mobile_copy,
            title: isArabic ? 'المحافظ الإلكترونية' : 'Mobile wallets',
            subtitle: isArabic
                ? 'فودافون كاش، أورنج، اتصالات، وي كاش، ومحافظ البنوك'
                : 'Vodafone Cash, Orange, Etisalat, WE & Bank Wallets',
          ),

          const SizedBox(height: VSPSpacing.md),

          Text(
            isArabic
                ? 'اختر وسيلة الدفع داخل بوابة Paymob.'
                : 'Choose your payment method in Paymob.',
            style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: VSPColors.surfaceAlt,
            shape: BoxShape.circle,
            border: Border.all(
              color: VSPColors.divider,
              width: 0.8,
            ),
          ),
          child: Icon(
            icon,
            color: VSPColors.textSecondary,
            size: 18,
          ),
        ),
        const SizedBox(width: VSPSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: VSPColors.textPrimary,
                  fontSize: VspTypeSize.bodySmall,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: VspSpace.hairline),
              Text(
                subtitle,
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VspTypeSize.caption,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
