import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/owner_financial_calculator.dart';
import 'owner_time_period_dropdown.dart';

/// كارت النظرة العامة للتحليلات للباقة الاحترافية (Pro Overview Analytics)
class OwnerProOverviewCard extends StatelessWidget {
  final OwnerFinancialMetrics metrics;
  final String selectedTimePeriod;
  final ValueChanged<String> onTimePeriodChanged;
  final VoidCallback onSettleDues;
  final bool isArabic;

  const OwnerProOverviewCard({
    super.key,
    required this.metrics,
    required this.selectedTimePeriod,
    required this.onTimePeriodChanged,
    required this.onSettleDues,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1),
      ),
      padding: const EdgeInsets.all(VSPSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isArabic ? 'الإيرادات' : 'Revenue',
                style: const TextStyle(
                  color: VSPColors.textPrimary,
                  fontSize: VspTypeSize.title,
                  fontWeight: FontWeight.w900,
                ),
              ),
              OwnerTimePeriodDropdown(
                selectedTimePeriod: selectedTimePeriod,
                onChanged: onTimePeriodChanged,
                isArabic: isArabic,
              ),
            ],
          ),
          const SizedBox(height: VSPSpacing.lg),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                metrics.totalPipeline.toStringAsFixed(0),
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: VSPColors.textPrimary,
                  letterSpacing: -1,
                  height: 1,
                ),
              ),
              const SizedBox(width: VSPSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  isArabic ? 'ج.م إجمالي الإيرادات' : 'EGP Total Revenue',
                  style: const TextStyle(color: Colors.white70, fontSize: VspTypeSize.bodySmall, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: VspSpace.inset),

          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(VSPRadius.md),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'كاش الملعب' : 'Pitch Cash',
                        style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.caption, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: VSPSpacing.xs),
                      Text(
                        '${metrics.pitchCashRevenue.toStringAsFixed(0)} ${isArabic ? "ج.م" : "EGP"}',
                        style: const TextStyle(color: VSPColors.textPrimary, fontSize: VspTypeSize.subtitle, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: VspSpace.compact),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(VSPRadius.md),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'إيرادات أونلاين (الفترة)' : 'Period Online Revenue',
                        style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.caption, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: VSPSpacing.xs),
                      Text(
                        '${metrics.digitalVspBalance.toStringAsFixed(0)} ${isArabic ? "ج.م" : "EGP"}',
                        style: const TextStyle(color: VSPColors.textPrimary, fontSize: VspTypeSize.subtitle, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: VspSpace.inset),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    '${metrics.activeBookingsCount} ${isArabic ? "حجوزات" : "Bookings"}',
                    style: const TextStyle(color: VSPColors.textPrimary, fontSize: VspTypeSize.label, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: VSPSpacing.sm),
                  Text('•', style: TextStyle(color: Colors.white.withValues(alpha: 0.2))),
                  const SizedBox(width: VSPSpacing.sm),
                  Text(
                    '${metrics.totalHours.toStringAsFixed(1)} ${isArabic ? "ساعات لعب" : "Hours"}',
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onSettleDues();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(VSPRadius.full),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Iconsax.document_download_copy, size: 13, color: Colors.white70),
                      const SizedBox(width: 5),
                      Text(
                        isArabic ? 'كشف الحساب' : 'Export Ledger',
                        style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.label, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
