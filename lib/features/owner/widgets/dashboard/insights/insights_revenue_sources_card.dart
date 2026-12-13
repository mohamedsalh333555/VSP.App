import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../../core/ui/tokens/vsp_type_size.dart';

/// Reusable framed progress bar item with title, percentage, formatted amount, and custom color.
class FramedMetricProgressBar extends StatelessWidget {
  final String title;
  final double amount;
  final double percentage;
  final Color color;
  final bool isArabic;
  final String? unit;

  const FramedMetricProgressBar({
    super.key,
    required this.title,
    required this.amount,
    required this.percentage,
    required this.color,
    required this.isArabic,
    this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final displayUnit = unit ?? (isArabic ? 'ج.م' : 'EGP');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: VSPSpacing.sm),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: VspTypeSize.bodySmall,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: VspSpace.tight),
            Text(
              '(${percentage.toStringAsFixed(0)}%)',
              style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
            ),
            const Spacer(),
            Text(
              '${amount.toStringAsFixed(0)} $displayUnit',
              style: const TextStyle(
                color: Colors.white,
                fontSize: VspTypeSize.body,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(VSPRadius.xs),
          child: LinearProgressIndicator(
            value: (percentage / 100.0).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: VSPColors.surface,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

/// Card showing revenue breakdown by collection method: Digital/Online vs Cash on arrival.
class InsightsRevenueSourcesCard extends StatelessWidget {
  final double digitalRevenue;
  final double digitalPct;
  final double cashRevenue;
  final double cashPct;
  final bool isArabic;

  const InsightsRevenueSourcesCard({
    super.key,
    required this.digitalRevenue,
    required this.digitalPct,
    required this.cashRevenue,
    required this.cashPct,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.lg),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Iconsax.wallet_3_copy, size: 15, color: VSPColors.textSecondary),
              const SizedBox(width: VSPSpacing.sm),
              Text(
                isArabic ? 'طرق التحصيل والإيراد' : 'COLLECTION & PAYMENT METHODS',
                style: const TextStyle(
                  color: VSPColors.textPrimary,
                  fontSize: VspTypeSize.body,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: VSPSpacing.lg),
          FramedMetricProgressBar(
            title: isArabic ? 'دفع إلكتروني ورقمي' : 'Digital & Online',
            amount: digitalRevenue,
            percentage: digitalPct,
            color: VSPColors.textPrimary,
            isArabic: isArabic,
          ),
          if (cashRevenue > 0.009) ...[
            const SizedBox(height: VspSpace.inset),
            FramedMetricProgressBar(
              title: isArabic ? 'تحصيلات نقدية سابقة (أرشيف)' : 'Historical Cash (Archive)',
              amount: cashRevenue,
              percentage: cashPct,
              color: VSPColors.textSecondary,
              isArabic: isArabic,
            ),
          ],
        ],
      ),
    );
  }
}
