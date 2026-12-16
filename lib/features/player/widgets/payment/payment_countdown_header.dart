import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';

/// Renders the booking hold countdown banner and the large checkout amount header card.
class PaymentCountdownHeader extends StatelessWidget {
  final int remainingSeconds;
  final bool showCountdown;
  final double amountToPay;
  final double? totalAmountWithFees;
  final bool isChampionship;
  final bool hasDeposit;
  final String currency;
  final bool isArabic;

  const PaymentCountdownHeader({
    super.key,
    required this.remainingSeconds,
    this.showCountdown = true,
    required this.amountToPay,
    this.totalAmountWithFees,
    required this.isChampionship,
    required this.hasDeposit,
    required this.currency,
    required this.isArabic,
  });

  static String formatCountdown(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final double displayAmount = totalAmountWithFees ?? amountToPay;
    final String formattedCurrencyAmount = VSPFinancialFormatter.formatCurrency(
      displayAmount,
      isArabic: isArabic,
    );

    return Column(
      children: [
        // 1. Hold Countdown Timer Banner (only for pitch bookings)
        if (!isChampionship && showCountdown) ...[
          Container(
            padding: const EdgeInsets.all(VSPSpacing.md),
            decoration: BoxDecoration(
              color: VSPColors.surface,
              borderRadius: BorderRadius.circular(VSPRadius.md),
              border: Border.all(color: VSPColors.divider),
            ),
            child: Row(
              children: [
                Icon(
                  Iconsax.timer_1_copy,
                  color: remainingSeconds <= 60 ? VSPColors.error : VSPColors.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: VSPSpacing.sm),
                Expanded(
                  child: Text(
                    isArabic ? 'الوقت المتبقي للحجز' : 'Time left to book',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: VSPColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: VSPSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: VSPSpacing.md,
                    vertical: VSPSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: remainingSeconds <= 60
                        ? VSPColors.error.withValues(alpha: 0.12)
                        : VSPColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(VSPRadius.sm),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      formatCountdown(remainingSeconds),
                      style: VSPTypography.numericStyle.copyWith(
                        color: remainingSeconds <= 60
                            ? VSPColors.error
                            : VSPColors.textPrimary,
                        fontSize: VspTypeSize.subtitle,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: VSPSpacing.lg),
        ],

        // 2. Amount Header Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(VSPSpacing.grid3),
          decoration: BoxDecoration(
            color: VSPColors.surface,
            borderRadius: BorderRadius.circular(VSPRadius.card),
            border: Border.all(color: VSPColors.divider),
          ),
          child: Column(
            children: [
              Text(
                totalAmountWithFees == null
                    ? (isArabic ? 'المبلغ قبل رسوم الدفع' : 'Amount before payment fees')
                    : (isArabic ? 'إجمالي الدفع' : 'Total due'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.bodySmall, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: VSPSpacing.xs),
              Text(
                formattedCurrencyAmount,
                textAlign: TextAlign.center,
                style: VSPTypography.numericStyle.copyWith(
                  color: VSPColors.textPrimary,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
