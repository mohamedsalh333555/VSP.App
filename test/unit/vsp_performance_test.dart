import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/utils/bounded_reads.dart';
import 'package:vsp_application/core/utils/profile_metrics.dart';
import 'package:vsp_application/features/player/services/payment_checkout_coordinator.dart';

void main() {
  for (final size in [100, 500, 1000, 5000, 10000]) {
    test('coalesces $size simultaneous local consumers per key', () async {
      final reads = BoundedReads<String, int>();
      var calls = 0;
      final source = Completer<int>();
      final requests = List.generate(size, (_) => reads.run('aswan', () {
        calls++;
        return source.future;
      }));
      expect(calls, 1);
      source.complete(42);
      expect(await Future.wait(requests), everyElement(42));
      expect(await reads.run('aswan', () async => 7), 7);
    });
  }

  test('independent keys, capacity, release on failure', () async {
    final reads = BoundedReads<String, int>(capacity: 2);
    final first = Completer<int>();
    final second = Completer<int>();
    final wait = reads.run('a', () => first.future);
    final other = reads.run('b', () => second.future);
    await expectLater(reads.run('c', () async => 0), throwsA(isA<ReadBusy>()));
    first.complete(1);
    second.complete(2);
    expect(await wait, 1);
    expect(await other, 2);
    await expectLater(reads.run('c', () => throw StateError('fixture')), throwsStateError);
    expect(await reads.run('c', () async => 3), 3);
  });

  testWidgets('timeout cooldown isolates the key and expires', (tester) async {
    var now = Duration.zero;
    final reads = BoundedReads<String, int>(now: () => now);
    final lateResult = Completer<int>();
    final check = expectLater(reads.run('a', () => lateResult.future),
        throwsA(isA<TimeoutException>()));
    await tester.pump(const Duration(seconds: 13));
    await check;
    await expectLater(reads.run('a', () async => 0), throwsA(isA<ReadBusy>()));
    expect(await reads.run('b', () async => 1), 1);
    now = const Duration(seconds: 5);
    expect(await reads.run('a', () async => 2), 2);
    lateResult.complete(9);
    await tester.pump();
  });

  test('profile windows reset, nearest-rank percentiles and 60Hz budgets', () {
    final window = FrameWindow();
    for (var i = 1; i < 120; i++) {
      expect(window.add(i, 16666), isNull);
    }
    expect(window.add(120, 16667),
        'frames=120 build_p95_us=114 raster_p95_us=16666 over_60hz_budget=1');
    for (var i = 0; i < 119; i++) {
      window.add(1, 1);
    }
    expect(window.add(1, 1), endsWith('over_60hz_budget=0'));
  });

  testWidgets('booking status polls do not stack while waiting', (tester) async {
    final coordinator = PaymentCheckoutCoordinator();
    addTearDown(coordinator.dispose);
    var calls = 0;
    final ready = Completer<void>();
    coordinator.startFallbackPolling(
      bookingId: 'synthetic',
      fetchBooking: (_) async {
        calls++;
        await ready.future;
        return null;
      },
      onConfirmed: (_) => fail('No booking'),
    );
    await tester.pump(const Duration(seconds: 25));
    expect(calls, 1);
    ready.complete();
    await tester.pump(const Duration(seconds: 6));
    expect(calls, 2);
    coordinator.dispose();
  });

  testWidgets('cancelled tournament read cannot stop a replacement poll', (tester) async {
    final coordinator = PaymentCheckoutCoordinator();
    addTearDown(coordinator.dispose);
    final pending = Completer<Map<String, dynamic>>();
    var calls = 0;
    var accepted = 0;
    final paid = <String, dynamic>{'success': true, 'payment_status': 'paid'};
    coordinator.startTournamentOrderPolling(
      orderReference: 'old',
      fetchStatus: (_) {
        calls++;
        return pending.future;
      },
      onPaid: (_) => fail('Late callback'),
    );
    await tester.pump(const Duration(seconds: 12));
    expect(calls, 1);
    coordinator.startTournamentOrderPolling(
      orderReference: 'new',
      fetchStatus: (_) async => paid,
      onPaid: (_) => accepted++,
    );
    pending.complete(paid);
    await tester.pump(const Duration(seconds: 12));
    expect(accepted, 1);
    coordinator.dispose();
  });
}
