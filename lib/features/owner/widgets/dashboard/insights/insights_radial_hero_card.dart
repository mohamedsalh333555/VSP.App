import 'package:flutter/material.dart';
import '../../../../../core/ui/tokens/vsp_tokens.dart';
import '../../radial_tick_gauge_painter.dart';

/// Revenue is paid booking value for scheduled dates; the ring is scheduled utilization.
class InsightsRadialHeroCard extends StatelessWidget {
  final double currentRevenue;
  final double? previousRevenue;
  final double occupancyRate;
  final bool hasCapacity;
  final bool isArabic;

  const InsightsRadialHeroCard({
    super.key, required this.currentRevenue, this.previousRevenue,
    required this.occupancyRate, required this.hasCapacity, required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final valid = hasCapacity && occupancyRate.isFinite && occupancyRate >= 0 && occupancyRate <= 100;
    final previous = previousRevenue;
    final change = previous != null && previous > 0 ? (currentRevenue - previous) / previous * 100 : null;
    final currency = isArabic ? 'ج.م' : 'EGP';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.card)),
      child: Column(children: [
        Text(isArabic ? 'قيمة الحجوزات المدفوعة' : 'Paid booking value',
          style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: VSPSpacing.sm),
        Semantics(
          label: valid ? (isArabic ? 'إشغال المواعيد ${occupancyRate.toStringAsFixed(1)} بالمئة' : 'Scheduled occupancy ${occupancyRate.toStringAsFixed(1)} percent') : (isArabic ? 'الإشغال غير متاح' : 'Occupancy unavailable'),
          child: SizedBox(width: 214, height: 214, child: Stack(alignment: Alignment.center, children: [
            CustomPaint(size: const Size(214, 214), painter: RadialTickGaugePainter(
              progress: valid ? occupancyRate / 100 : 0, activeColor: VSPColors.accent,
              inactiveColor: VSPColors.divider, totalTicks: 52, tickLength: 14, strokeWidth: 2.6)),
            Padding(padding: const EdgeInsets.all(31), child: Column(mainAxisSize: MainAxisSize.min, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(currentRevenue.toStringAsFixed(currentRevenue % 1 == 0 ? 0 : 2),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900))),
              Text(currency, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: VSPSpacing.sm),
              Text(valid ? '${occupancyRate.toStringAsFixed(occupancyRate < 1 && occupancyRate > 0 ? 1 : 0)}%' : '—',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: valid ? VSPColors.accent : VSPColors.textSecondary)),
              Text(isArabic ? 'إشغال المواعيد' : 'Scheduled occupancy', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            ])),
          ])),
        ),
        if (previous != null) ...[
          const SizedBox(height: VSPSpacing.sm),
          Text('${isArabic ? 'الفترة السابقة المماثلة' : 'Preceding equal period'}: ${previous.toStringAsFixed(2)} $currency',
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          if (change != null)
            Text('${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}%',
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ]),
    );
  }
}
