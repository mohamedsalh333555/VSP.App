import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/navigation/deep_link_replay_queue.dart';

void main() {
  test(
    'concurrent auth events deliver a persisted invitation only once',
    () async {
      final queue = DeepLinkReplayQueue();
      final pause = Completer<void>();
      String? pending = '/collective/fixture-invite';
      final delivered = <String>[];
      Future<void> replay() => queue.serialize(() async {
        final current = pending;
        if (current == null) return;
        await pause.future;
        delivered.add(current);
        pending = null;
      });
      final first = replay();
      final second = replay();
      pause.complete();
      await Future.wait([first, second]);
      expect(delivered, ['/collective/fixture-invite']);
    },
  );

  test('a failed storage attempt does not block the next link', () async {
    final queue = DeepLinkReplayQueue();
    await expectLater(
      queue.serialize(() async => throw StateError('fixture storage failure')),
      throwsStateError,
    );
    var handled = false;
    await queue.serialize(() async {
      handled = true;
    });
    expect(handled, isTrue);
  });

  test(
    'deduplicates initial and stream events without blocking later intentional opens',
    () {
      final queue = DeepLinkReplayQueue();
      final time = DateTime(2027);
      queue.markDispatched('/collective/fixture', time);
      expect(
        queue.wasJustDispatched(
          '/collective/fixture',
          time.add(const Duration(milliseconds: 500)),
        ),
        isTrue,
      );
      expect(queue.wasJustDispatched('/collective/other', time), isFalse);
      expect(
        queue.wasJustDispatched(
          '/collective/fixture',
          time.add(const Duration(seconds: 2)),
        ),
        isFalse,
      );
    },
  );
}
