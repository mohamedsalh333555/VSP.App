import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/insights/insights_radial_hero_card.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/owner_operational_finance_card.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/owner_pro_insights_view.dart';
import 'package:vsp_application/models/dashboard_analytics.dart';

void main() {
  testWidgets('gauge displays paid value and honest missing capacity', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: InsightsRadialHeroCard(
      currentRevenue: 1050, occupancyRate: 70, hasCapacity: true, isArabic: false,
    ))));
    expect(find.text('1050'), findsOneWidget);
    expect(find.text('70%'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: InsightsRadialHeroCard(
      currentRevenue: 0, occupancyRate: 0, hasCapacity: false, isArabic: false,
    ))));
    expect(find.text('—'), findsOneWidget);
    expect(find.text('0%'), findsNothing);
  });
  testWidgets('fixed duration avoids duplicating booking count as hours', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: OwnerDailySummary(
      analytics: DashboardAnalytics(bookings: BookingsData(totalCount: 7),
        capacity: CapacityData(totalOperatingHours: 10, bookedHours: 7, unbookedHours: 3, occupancyRate: 70)),
      isArabic: false, isPeriod: true,
    ))));
    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Booked hours'), findsNothing);
    expect(find.text('Unbooked hours'), findsOneWidget);
  });
  testWidgets('unknown balance cannot request payout', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: OwnerOperationalFinanceCard(
      collectedOnline: 0, onlinePending: 0, onlineHeld: 0, availableBalance: 100,
      isProOwner: true, isArabic: false, balanceKnown: false, dailyKnown: false,
      onOpenLedger: () {}, onRequestPayout: () => fail('Unknown balance cannot be withdrawn'),
    ))));
    expect(find.text('—'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Request payout')).onPressed, isNull);
  });
}
