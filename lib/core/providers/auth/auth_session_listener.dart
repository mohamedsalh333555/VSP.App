import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/auth_service.dart';
import '../../services/logger_service.dart';

/// Owns both the auth subscription and its startup timeout.
class AuthSessionListener {
  AuthSessionListener._(this._subscription, this._timeout);

  final StreamSubscription<User?> _subscription;
  final Timer _timeout;

  static AuthSessionListener start({
    required AuthService authService,
    required bool Function() isInitializing,
    required VoidCallback onTimeout,
    required Future<void> Function(User?) onAuthStateChange,
  }) {
    return AuthSessionListener._(
      authService.authStateChanges.listen((user) async {
        await onAuthStateChange(user);
      }),
      Timer(const Duration(seconds: 5), () {
        if (isInitializing()) {
          onTimeout();
          VSPLogger.w(
            'Auth Safe-Timeout triggered: Supabase auth stream did not emit.',
          );
        }
      }),
    );
  }

  void dispose() {
    _timeout.cancel();
    unawaited(_subscription.cancel());
  }
}
