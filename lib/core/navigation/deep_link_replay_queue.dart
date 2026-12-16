/// The initial app link, resumed links and authentication readiness callbacks
/// all share one queue, so only one operation owns pending-link storage.
class DeepLinkReplayQueue {
  Future<void> _tail = Future<void>.value();
  String? _lastRoute;
  DateTime? _lastRouteAt;

  Future<void> serialize(Future<void> Function() action) {
    final next = _tail.then((_) => action());
    // A storage failure must not stop later events from running.
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  bool wasJustDispatched(String route, DateTime now) {
    final previous = _lastRouteAt;
    return _lastRoute == route &&
        previous != null &&
        !now.isBefore(previous) &&
        now.difference(previous) < const Duration(seconds: 2);
  }

  void markDispatched(String route, DateTime now) {
    _lastRoute = route;
    _lastRouteAt = now;
  }
}
