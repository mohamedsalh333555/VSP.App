import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:vsp_application/core/services/analytics_service.dart';

void main() {
  test('isolated demo analytics does not require Firebase initialization', () async {
    expect(AnalyticsService.observer, isA<NavigatorObserver>());
    await AnalyticsService.logEvent(name: 'demo_launch_test');
    await AnalyticsService.setUserProperties(userId: 'synthetic-demo-user');
  });
}
