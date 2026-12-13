import 'dart:async';
import 'dart:collection';

/// For optional, read-only data. No results or failures survive completion.
/// Each key includes the viewer, operation and all query parameters.
class BoundedReads<K, V> {
  BoundedReads({
    this.capacity = 6,
    this.timeout = const Duration(seconds: 12),
    this.cooldown = const Duration(seconds: 5),
    Duration Function()? now,
  }) : _now = now ?? _clock();

  static Duration Function() _clock() {
    final clock = Stopwatch()..start();
    return () => clock.elapsed;
  }

  final int capacity;
  final Duration timeout;
  final Duration cooldown;
  final Duration Function() _now;
  final _pending = <K, Future<V>>{};
  final _breaks = LinkedHashMap<K, Duration>();

  Future<V> run(K key, Future<V> Function() read) {
    final existing = _pending[key];
    if (existing != null) return existing;
    final current = _now();
    _breaks.removeWhere((_, until) => current >= until);
    if (_pending.length >= capacity || _breaks.containsKey(key)) {
      return Future<V>.error(const ReadBusy());
    }
    final result = Completer<V>();
    _pending[key] = result.future;
    unawaited(_execute(key, read, result));
    return result.future;
  }

  Future<void> _execute(
    K key,
    Future<V> Function() read,
    Completer<V> result,
  ) async {
    try {
      result.complete(await Future<V>.sync(read).timeout(timeout));
    } catch (error, stack) {
      if (error is TimeoutException && capacity > 0) {
        if (_breaks.length >= capacity) _breaks.remove(_breaks.keys.first);
        _breaks[key] = _now() + cooldown;
      }
      result.completeError(error, stack);
    } finally {
      _pending.remove(key);
    }
  }
}

class ReadBusy implements Exception {
  const ReadBusy();
}
