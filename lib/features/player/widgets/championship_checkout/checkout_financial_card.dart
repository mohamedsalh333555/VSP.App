import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';

class CheckoutFinancialCard extends StatelessWidget {
  final double entryFee;
  final double serviceFee;
  final double totalCheckoutPrice;

  const CheckoutFinancialCard({
    super.key,
    required this.entryFee,
    required this.serviceFee,
    required this.totalCheckoutPrice,
  });

  void _showFeeTransparencyModal(BuildContext context, bool isArabic) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSPColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(VSPRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(VSPSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VSPColors.divider,
                    borderRadius: BorderRadius.circular(VspCorner.track),
                  ),
                ),
              ),
              const SizedBox(height: VSPSpacing.lg),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(VSPSpacing.sm),
                    decoration: BoxDecoration(
                      color: VSPColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(VspCorner.compact),
                    ),
                    child: const Icon(Iconsax.info_circle_copy, color: VSPColors.accent, size: 20),
                  ),
                  const SizedBox(width: VSPSpacing.md),
                  Text(
                    isArabic ? 'رسوم المنصة' : 'Platform fee',
                    style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.title, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: VSPSpacing.lg),
              Text(
                isArabic
                    ? 'رسوم خدمات المنصة تغطي تكاليف المعاملات البنكية المشفرة، وتأمين الجوائز، وتنظيم الجداول والقرعة إلكترونياً، والدعم الفني المباشر للبطولات.'
                    : 'The platform service fee covers encrypted payment processing, prize pool escrow, automated bracket generation, and dedicated tournament management support.',
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.body, height: 1.6),
              ),
              const SizedBox(height: VSPSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VSPColors.accent,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(isArabic ? 'فهمت ذلك' : 'Got it', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic ? 'تفاصيل الرسوم' : 'Fee breakdown',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const Divider(color: VSPColors.divider, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(isArabic ? 'اشتراك البطولة' : 'Entry fee', style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.bodySmall)),
              Text(VSPFinancialFormatter.formatCurrency(entryFee, isArabic: isArabic), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: VSPSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    isArabic ? 'رسوم خدمات المنصة:' : 'Platform Service Fee:',
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.bodySmall),
                  ),
                  const SizedBox(width: VspSpace.tight),
                  GestureDetector(
                    onTap: () => _showFeeTransparencyModal(context, isArabic),
                    child: const Icon(
                      Iconsax.info_circle_copy,
                      size: 14,
                      color: VSPColors.accent,
                    ),
                  ),
                ],
              ),
              Text(
                VSPFinancialFormatter.formatCurrency(serviceFee, isArabic: isArabic),
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.bodySmall),
              ),
            ],
          ),
          const Divider(color: VSPColors.divider, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isArabic ? 'الإجمالي' : 'Total due',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.subtitle),
              ),
              Text(
                VSPFinancialFormatter.formatCurrency(totalCheckoutPrice, isArabic: isArabic),
                style: const TextStyle(color: VSPColors.accent, fontWeight: FontWeight.w900, fontSize: VspTypeSize.section),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
