/// Serializes registration and detachment on this installation.
class NotificationTokenLifecycle {
  Future<void> _tail = Future<void>.value();
  String? _closingUser;
  final Map<String, Set<String>> _tokens = {};

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }

  bool isClosing(String userId) => _closingUser == userId;

  void confirmSignedOut() => _closingUser = null;

  Future<void> register(String userId, String rawToken, {
    required bool Function() isCurrent,
    required Future<void> Function(String) store,
  }) {
    final token = rawToken.trim();
    if (token.isEmpty || isClosing(userId)) return Future<void>.value();
    return _enqueue(() async {
      if (!isCurrent() || isClosing(userId)) return;
      (_tokens[userId] ??= <String>{}).add(token);
      await store(token);
    });
  }

  Future<void> detach(String userId, {
    required Future<String?> Function() currentToken,
    required Future<void> Function(Set<String>) remove,
  }) {
    _closingUser = userId;
    return _enqueue(() async {
      final tokens = {...?_tokens[userId]};
      final current = (await currentToken())?.trim();
      if (current != null && current.isNotEmpty) tokens.add(current);
      if (tokens.isNotEmpty) await remove(tokens);
      _tokens.remove(userId);
    });
  }
}
