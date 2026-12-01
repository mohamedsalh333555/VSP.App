import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/utils/owner_financial_calculator.dart';
import '../../../../data/models.dart';
import '../../../../models/dashboard_analytics.dart';
import '../../../../models/dashboard_filter.dart';
import 'insights/insights_radial_hero_card.dart';
import 'insights/insights_top_filters_row.dart';

/// قسم التحليلات والقرارات التشغيلية اليومية للمالك (Strategic Business Insights Tab)
class OwnerProInsightsView extends StatelessWidget {
  final List<Booking> allBookings;
  final OwnerFinancialMetrics metrics;
  final List<Stadium> stadiums;
  final String selectedTimePeriod;
  final String selectedStadiumFilter;
  final ValueChanged<String> onTimePeriodChanged;
  final ValueChanged<String> onStadiumFilterChanged;
  final void Function(DateTime start, DateTime end)? onCustomRangeSelected;
  final DashboardAnalytics? analytics;
  final DashboardAnalytics? previousAnalytics;
  final List<OwnerTrendPoint> trend;
  final bool isLoading;
  final DashboardFilter? dashboardFilter;
  final Function(int)? onNavigateTab;
  final bool isArabic;

  const OwnerProInsightsView({
    super.key,
    required this.allBookings,
    required this.metrics,
    required this.stadiums,
    required this.selectedTimePeriod,
    required this.selectedStadiumFilter,
    required this.onTimePeriodChanged,
    required this.onStadiumFilterChanged,
    this.onCustomRangeSelected,
    this.analytics,
    this.previousAnalytics,
    this.trend = const [],
    this.isLoading = false,
    this.dashboardFilter,
    this.onNavigateTab,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final data = analytics;
    final filter = dashboardFilter;
    final dateLabel = filter == null ? '' :
        '${filter.startDate.day}/${filter.startDate.month}/${filter.startDate.year} – '
        '${filter.endDate.subtract(const Duration(days: 1)).day}/'
        '${filter.endDate.subtract(const Duration(days: 1)).month}/'
        '${filter.endDate.subtract(const Duration(days: 1)).year}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InsightsTopFiltersRow(
          selectedStadiumFilter: selectedStadiumFilter,
          selectedTimePeriod: selectedTimePeriod,
          stadiums: stadiums,
          onStadiumFilterChanged: onStadiumFilterChanged,
          onTimePeriodChanged: onTimePeriodChanged,
          onCustomRangeSelected: onCustomRangeSelected,
          isArabic: isArabic,
        ),
        const SizedBox(height: VSPSpacing.md),
        if (dateLabel.isNotEmpty)
          Text(dateLabel, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: VSPSpacing.sm),
        if (data == null)
          Padding(
            padding: const EdgeInsets.all(VSPSpacing.md),
            child: Center(child: Text(isLoading
                ? (isArabic ? 'جارٍ تحميل التحليلات' : 'Loading analytics')
                : (isArabic ? 'بيانات التحليلات غير متاحة' : 'Analytics unavailable'))),
          )
        else ...[
          InsightsRadialHeroCard(
            currentRevenue: data.revenue.onlineCollected,
            previousRevenue: previousAnalytics?.revenue.onlineCollected,
            occupancyRate: data.capacity.occupancyRate,
            hasCapacity: data.capacity.totalOperatingHours > 0,
            isArabic: isArabic,
          ),
          const SizedBox(height: VSPSpacing.md),
          OwnerDailySummary(analytics: data, isArabic: isArabic, isPeriod: true),
          const SizedBox(height: VSPSpacing.md),
          if (trend.isNotEmpty)
            OwnerBookingTrend(points: trend, isArabic: isArabic),
        ],
      ],
    );
  }

}

/// Server-reported scheduled utilization, not attendance or profit.
class OwnerDailySummary extends StatelessWidget {
  final DashboardAnalytics analytics;
  final bool isArabic;
  final bool isPeriod;
  const OwnerDailySummary({super.key, required this.analytics, required this.isArabic, this.isPeriod = false});

  @override
  Widget build(BuildContext context) {
    final capacity = analytics.capacity;
    String hours(double n) => n.toStringAsFixed(n % 1 == 0 ? 0 : 1);
    final valid = capacity.totalOperatingHours > 0 && capacity.bookedHours >= 0 &&
        capacity.bookedHours <= capacity.totalOperatingHours;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(isPeriod ? (isArabic ? 'استغلال ساعات التشغيل المسجلة' : 'Scheduled utilization')
          : (isArabic ? 'ملخص اليوم · جميع الملاعب' : 'Today · all pitches'),
          style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: VSPSpacing.sm),
      Row(children: [
        Expanded(child: _tile(context, '${analytics.bookings.totalCount}', isArabic ? 'حجوزات مسجلة' : 'Bookings')),
        const SizedBox(width: VSPSpacing.sm),
        if (valid && (capacity.bookedHours - analytics.bookings.totalCount).abs() > 0.01) ...[
          Expanded(child: _tile(context, hours(capacity.bookedHours), isArabic ? 'ساعات محجوزة' : 'Booked hours')),
          const SizedBox(width: VSPSpacing.sm),
        ],
        Expanded(child: _tile(context, valid ? hours(capacity.unbookedHours) : '—', isArabic ? 'ساعات غير محجوزة' : 'Unbooked hours')),
      ]),
      if (valid) ...[
        const SizedBox(height: VSPSpacing.sm),
        ClipRRect(borderRadius: BorderRadius.circular(VSPRadius.full),
          child: LinearProgressIndicator(value: (capacity.bookedHours / capacity.totalOperatingHours).clamp(0.0, 1.0).toDouble(),
            minHeight: 6, color: VSPColors.accent, backgroundColor: VSPColors.divider)),
      ],
    ]);
  }

  Widget _tile(BuildContext context, String value, String label) => Container(
    padding: const EdgeInsets.all(VSPSpacing.sm),
    decoration: BoxDecoration(color: VSPColors.surface, borderRadius: BorderRadius.circular(VSPRadius.md)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: VSPSpacing.xs),
      Text(label, style: Theme.of(context).textTheme.bodySmall, maxLines: 2),
    ]),
  );
}

class OwnerTrendPoint {
  final DashboardFilter filter;
  final int bookings;
  const OwnerTrendPoint({required this.filter, required this.bookings});
}

class OwnerBookingTrend extends StatelessWidget {
  final List<OwnerTrendPoint> points;
  final bool isArabic;
  const OwnerBookingTrend({super.key, required this.points, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final maximum = points.fold<int>(1, (max, point) => point.bookings > max ? point.bookings : max);
    String date(DateTime d) => '${d.day}/${d.month}';
    return Container(
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(color: VSPColors.surface, borderRadius: BorderRadius.circular(VSPRadius.card)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(isArabic ? 'توزيع الحجوزات خلال الفترة' : 'Bookings across the period',
          style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: VSPSpacing.md),
        for (final point in points) ...[
          Row(children: [
            Expanded(child: Text(
              point.filter.endDate.difference(point.filter.startDate).inDays <= 1
                ? date(point.filter.startDate)
                : '${date(point.filter.startDate)} – ${date(DateTime(point.filter.endDate.year, point.filter.endDate.month, point.filter.endDate.day - 1))}',
              style: Theme.of(context).textTheme.bodySmall)),
            Text('${point.bookings}', style: Theme.of(context).textTheme.titleSmall),
          ]),
          const SizedBox(height: VSPSpacing.xs),
          ClipRRect(borderRadius: BorderRadius.circular(VSPRadius.full),
            child: LinearProgressIndicator(value: point.bookings / maximum,
              color: VSPColors.accent, backgroundColor: VSPColors.divider, minHeight: 7)),
          const SizedBox(height: VSPSpacing.sm),
        ],
      ]),
    );
  }
}
