import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/models/dashboard_filter.dart';

void main() {
  test('clearing a court filter really selects all courts', () {
    final selected = DashboardFilter.today().copyWith(courtId: 'court');
    expect(selected.copyWith(courtId: null).courtId, isNull);
  });
  test('comparison has the same calendar-day length and court', () {
    final filter = DashboardFilter.custom(DateTime(2026, 11, 28), DateTime(2026, 12, 1)).copyWith(courtId: 'court');
    final previous = filter.previousPeriod();
    expect(previous.startDate, DateTime(2026, 11, 24));
    expect(previous.endDate, DateTime(2026, 11, 28));
    expect(previous.courtId, 'court');
  });
  test('current month and year stop at the end of today', () {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    expect(DashboardFilter.thisMonth().endDate, tomorrow);
    expect(DashboardFilter.thisYear().endDate, tomorrow);
  });
}
