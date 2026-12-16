import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/services/notification/notification_token_lifecycle.dart';

void main() {
  test('detachment drains in-flight registration and suppresses queued and late events', () async {
    final lifecycle = NotificationTokenLifecycle();
    final started = Completer<void>();
    final finish = Completer<void>();
    final writes = <String>[];
    final detached = <Set<String>>[];
    final inFlight = lifecycle.register('owner', 'earlier',
      isCurrent: () => true, store: (token) async {
        started.complete();
        await finish.future;
        writes.add(token);
      });
    await started.future;
    final queued = lifecycle.register('owner', 'queued',
      isCurrent: () => true, store: (token) async { writes.add(token); });
    final retiring = lifecycle.detach('owner',
      currentToken: () async => 'persisted',
      remove: (tokens) async { detached.add(tokens); });
    await lifecycle.register('owner', 'late',
      isCurrent: () => true, store: (token) async { writes.add(token); });
    expect(detached, isEmpty);
    finish.complete();
    await Future.wait([inFlight, queued, retiring]);
    expect(writes, ['earlier']);
    expect(detached.single, {'earlier', 'persisted'});
    lifecycle.confirmSignedOut();
    await lifecycle.register('owner', 'new-session',
      isCurrent: () => true, store: (token) async { writes.add(token); });
    expect(writes, ['earlier', 'new-session']);
  });

  test('changed identity is not written and failed writes do not poison the queue', () async {
    final lifecycle = NotificationTokenLifecycle();
    await lifecycle.register('old', 'token', isCurrent: () => false,
      store: (_) async { fail('Stale session wrote device token'); });
    await expectLater(lifecycle.register('new', 'maybe-written', isCurrent: () => true,
      store: (_) async { throw StateError('transport'); }), throwsStateError);
    await lifecycle.detach('new', currentToken: () async => null,
      remove: (tokens) async { expect(tokens, {'maybe-written'}); });
  });
}
