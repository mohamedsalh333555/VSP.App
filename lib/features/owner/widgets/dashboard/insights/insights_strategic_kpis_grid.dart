import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../../core/utils/arabic_plural_utils.dart';

/// 2x2 grid of strategic KPI metric cards (Bookings, Lost Revenue, Occupancy, Ticket Price).
/// Each card is interactive and triggers a detailed explanatory bottom sheet on tap.
class InsightsStrategicKpisGrid extends StatelessWidget {
  final int totalBookingsToday;
  final int onlinePaidCount;
  final double lostRevenue;
  final double unbookedHours;
  final double occupancyRate;
  final double totalHoursBookedToday;
  final double totalAvailableHours;
  final double averageBookingPrice;
  final String periodLabel;
  final String? occupancyDisplay;
  final bool isArabic;

  const InsightsStrategicKpisGrid({
    super.key,
    required this.totalBookingsToday,
    required this.onlinePaidCount,
    required this.lostRevenue,
    required this.unbookedHours,
    required this.occupancyRate,
    required this.totalHoursBookedToday,
    required this.totalAvailableHours,
    required this.averageBookingPrice,
    this.periodLabel = 'اليوم',
    this.occupancyDisplay,
    required this.isArabic,
  });

  static void showKpiExplanationSheet(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required String explanation,
    required bool isArabic,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSPColors.surface,
      barrierColor: Colors.black87,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(VSPRadius.xl)),
        side: BorderSide(color: VSPColors.divider, width: 1),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Grabber Handle
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: VSPColors.textMuted,
                      borderRadius: BorderRadius.circular(VSPRadius.xs),
                    ),
                  ),
                ),
                const SizedBox(height: VspSpace.roomy),

                // Icon + Title + Value
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: VSPColors.inputFill,
                        borderRadius: BorderRadius.circular(VSPRadius.chip),
                        border: Border.all(color: VSPColors.divider),
                      ),
                      child: const Icon(Iconsax.info_circle_copy, size: 20, color: VSPColors.textSecondary),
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
                              fontSize: VspTypeSize.title,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: VspSpace.hairline),
                          Text(
                            value,
                            style: const TextStyle(
                              color: VSPColors.textPrimary,
                              fontSize: VspTypeSize.bodySmall,
                              fontWeight: FontWeight.w600,
                            ).merge(VSPTypography.numericStyle),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: VSPSpacing.lg),

                // Explanation Box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(VspSpace.inset),
                  decoration: BoxDecoration(
                    color: VSPColors.surface,
                    borderRadius: BorderRadius.circular(VSPRadius.input),
                    border: Border.all(color: VSPColors.divider),
                  ),
                  child: Text(
                    explanation,
                    style: const TextStyle(
                      color: VSPColors.textSecondary,
                      fontSize: VspTypeSize.bodySmall,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: VspSpace.roomy),

                // Close Button
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: VSPColors.divider),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(VSPRadius.chip),
                      ),
                      backgroundColor: VSPColors.surface,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      isArabic ? 'إغلاق' : 'Close',
                      style: const TextStyle(
                        color: VSPColors.textPrimary,
                        fontSize: VspTypeSize.body,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: VSPSpacing.sm),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFramedKpiCard({
    required IconData icon,
    required String value,
    required String label,
    required String subtext,
    Widget? extraBadge,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap?.call();
        },
        borderRadius: BorderRadius.circular(VSPRadius.md),
        splashColor: Colors.white.withValues(alpha: 0.05),
        highlightColor: Colors.white.withValues(alpha: 0.03),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: VSPColors.surface,
            borderRadius: BorderRadius.circular(VSPRadius.md),
            border: Border.all(color: VSPColors.divider, width: 1.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: VSPColors.iconBadgeBg,
                      borderRadius: BorderRadius.circular(VSPRadius.sm),
                      border: Border.all(color: VSPColors.divider),
                    ),
                    child: Icon(icon, size: 16, color: VSPColors.textSecondary),
                  ),
                  const Icon(
                    Iconsax.info_circle_copy,
                    size: 13,
                    color: VSPColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: VspSpace.compact),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        style: const TextStyle(
                          color: VSPColors.textPrimary,
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ).merge(VSPTypography.numericStyle),
                      ),
                    ),
                  ),
                  if (extraBadge != null) ...[
                    const SizedBox(width: VSPSpacing.xs),
                    extraBadge,
                  ],
                ],
              ),
              const SizedBox(height: VspSpace.hairline),
              Text(
                label,
                style: const TextStyle(
                  color: VSPColors.textPrimary,
                  fontSize: VspTypeSize.label,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: VspSpace.hairline),
              Text(
                subtext,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: VSPColors.textMuted,
                  fontSize: VspTypeSize.caption,
                  fontWeight: FontWeight.w400,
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
    final effectiveOccupancy = occupancyDisplay ??
        (occupancyRate < 1 && occupancyRate > 0
            ? '${occupancyRate.toStringAsFixed(1)}%'
            : '${occupancyRate.toStringAsFixed(0)}%');

    return Column(
      children: [
        // Row 1: Bookings + Lost Potential
        Row(
          children: [
            Expanded(
              child: _buildFramedKpiCard(
                icon: Iconsax.calendar_1_copy,
                value: '$totalBookingsToday',
                label: isArabic ? 'حجوزات $periodLabel' : 'Bookings ($periodLabel)',
                subtext: (totalBookingsToday - onlinePaidCount) > 0
                    ? (isArabic
                        ? '$onlinePaidCount إلكتروني • ${totalBookingsToday - onlinePaidCount} سابق'
                        : '$onlinePaidCount online • ${totalBookingsToday - onlinePaidCount} legacy')
                    : (isArabic
                        ? '$onlinePaidCount حجز إلكتروني'
                        : '$onlinePaidCount online bookings'),
                onTap: () => showKpiExplanationSheet(
                  context,
                  title: isArabic ? 'حجوزات $periodLabel' : 'Bookings ($periodLabel)',
                  value: isArabic
                      ? '${ArabicPluralUtils.formatBookingCount(totalBookingsToday, isArabic: true)} ($onlinePaidCount حجز إلكتروني)'
                      : '$totalBookingsToday bookings ($onlinePaidCount online)',
                  icon: Iconsax.calendar_1_copy,
                  explanation: isArabic
                      ? 'يمثل إجمالي عدد الحجوزات المؤكدة لملعبك خلال فترة ($periodLabel) والمدفوعة إلكترونياً عبر بوابة Paymob المعتمدة.'
                      : 'Represents the total confirmed bookings for your venue during ($periodLabel) settled electronically via Paymob.',
                  isArabic: isArabic,
                ),
              ),
            ),
            const SizedBox(width: VSPSpacing.md),
            Expanded(
              child: _buildFramedKpiCard(
                icon: Iconsax.moneys_copy,
                value: '${lostRevenue.toStringAsFixed(0)} ${isArabic ? "ج.م" : "EGP"}',
                label: isArabic ? 'القيمة التقديرية للساعات الشاغرة' : 'Estimated unused capacity',
                subtext: isArabic
                    ? '${ArabicPluralUtils.formatHourCount(unbookedHours, isArabic: true)} شاغرة $periodLabel'
                    : '${unbookedHours.toStringAsFixed(1)} unbooked hrs',
                onTap: () => showKpiExplanationSheet(
                  context,
                  title: isArabic ? 'القيمة التقديرية للساعات الشاغرة' : 'Estimated unused capacity',
                  value: isArabic
                      ? '${lostRevenue.toStringAsFixed(0)} ج.م (${ArabicPluralUtils.formatHourCount(unbookedHours, isArabic: true)} شاغرة $periodLabel)'
                      : '${lostRevenue.toStringAsFixed(0)} EGP (${unbookedHours.toStringAsFixed(1)} unbooked hrs)',
                  icon: Iconsax.moneys_copy,
                  explanation: isArabic
                      ? 'القيمة المالية التقديرية للساعات الشاغرة التي لم تُحجز في ($periodLabel) بناءً على سعر الساعة للملعب. يوضح لك هذا الرقم الإيراد المفقود الذي كان بإمكانك تحقيقه إذا عمل الملعب بكامل طاقته.'
                      : 'The estimated financial value of unbooked hours during ($periodLabel) based on your hourly pitch rate. Shows the missed revenue opportunity.',
                  isArabic: isArabic,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: VSPSpacing.md),

        // Row 2: Actual Occupancy + Avg Ticket Price
        Row(
          children: [
            Expanded(
              child: _buildFramedKpiCard(
                icon: Iconsax.chart_square_copy,
                value: effectiveOccupancy,
                extraBadge: (occupancyRate > 0 && occupancyRate < 1)
                    ? Text(
                        isArabic ? '(أقل من 1%)' : '(<1%)',
                        style: const TextStyle(fontSize: VspTypeSize.micro, color: VSPColors.textMuted, fontWeight: FontWeight.bold),
                      )
                    : null,
                label: isArabic ? 'نسبة الإشغال الفعلية' : 'Actual Occupancy',
                subtext: isArabic
                    ? '${totalHoursBookedToday.toStringAsFixed(1)} من ${totalAvailableHours.toStringAsFixed(0)} ساعة'
                    : '${totalHoursBookedToday.toStringAsFixed(1)} of ${totalAvailableHours.toStringAsFixed(0)} hrs',
                onTap: () => showKpiExplanationSheet(
                  context,
                  title: isArabic ? 'نسبة الإشغال الفعلية' : 'Actual Occupancy Rate',
                  value: isArabic
                      ? '$effectiveOccupancy (${totalHoursBookedToday.toStringAsFixed(1)} من ${totalAvailableHours.toStringAsFixed(0)} ساعة متاحة)'
                      : '$effectiveOccupancy (${totalHoursBookedToday.toStringAsFixed(1)} of ${totalAvailableHours.toStringAsFixed(0)} available hrs)',
                  icon: Iconsax.chart_square_copy,
                  explanation: isArabic
                      ? 'النسبة المئوية لعدد الساعات المحجوزة بالفعل في ($periodLabel) مقارنة بإجمالي عدد الساعات التشغيلية المتاحة في الملعب.'
                      : 'The percentage of operational hours actually booked during ($periodLabel) compared to the total available hours.',
                  isArabic: isArabic,
                ),
              ),
            ),
            const SizedBox(width: VSPSpacing.md),
            Expanded(
              child: _buildFramedKpiCard(
                icon: Iconsax.ticket_copy,
                value: '${averageBookingPrice.toStringAsFixed(0)} ${isArabic ? "ج.م" : "EGP"}',
                label: isArabic ? 'متوسط سعر الحجز' : 'Avg. Ticket Price',
                subtext: isArabic ? 'لكل حجز مسجل $periodLabel' : 'per registered booking',
                onTap: () => showKpiExplanationSheet(
                  context,
                  title: isArabic ? 'متوسط سعر الحجز' : 'Average Booking Price',
                  value: isArabic
                      ? '${averageBookingPrice.toStringAsFixed(0)} ج.م لكل حجز مسجل'
                      : '${averageBookingPrice.toStringAsFixed(0)} EGP per registered booking',
                  icon: Iconsax.ticket_copy,
                  explanation: isArabic
                      ? 'متوسط الإيراد الناتج عن كل حجز تم تسجيله في ($periodLabel)، ويتم حسابه بقسمة إجمالي إيرادات الفترة على عدد الحجوزات.'
                      : 'The average revenue generated per booking during ($periodLabel), calculated by dividing total period revenue by total bookings count.',
                  isArabic: isArabic,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
