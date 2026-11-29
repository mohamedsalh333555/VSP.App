import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/services/auth_service.dart';
import 'package:vsp_application/core/services/notification/notification_ui_helper.dart';
import 'package:vsp_application/features/owner/screens/owner_ledger_screen.dart';

class _NoopAuthService extends AuthService {
  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();
}

class _ConfigurableAuthProvider extends AuthProvider {
  bool _authState;
  bool _initState;
  UserModel? _model;
  User? _supaUser;

  _ConfigurableAuthProvider({
    bool isAuthenticated = false,
    bool isInitializing = false,
    UserModel? userModel,
    User? supabaseUser,
  }) : _authState = isAuthenticated,
       _initState = isInitializing,
       _model = userModel,
       _supaUser = supabaseUser,
       super(authService: _NoopAuthService());

  @override
  bool get isAuthenticated => _authState;

  @override
  bool get isInitializing => _initState;

  @override
  UserModel? get userModel => _model;

  @override
  User? get currentUser => _supaUser;

  @override
  bool get isOwner => _authState && _model != null && _model!.isOwner;

  @override
  bool get isPlayer => _authState && _model != null && _model!.isPlayer;

  void updateSession({
    required bool isAuthenticated,
    required bool isInitializing,
    UserModel? userModel,
    User? supabaseUser,
  }) {
    _authState = isAuthenticated;
    _initState = isInitializing;
    _model = userModel;
    _supaUser = supabaseUser;
    notifyListeners();
  }
}

User _fakeUser(String id) => User(
  id: id,
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: '2026-01-01T00:00:00Z',
);

UserModel _fakeModel(String id, String role) => UserModel(
  uid: id,
  name: 'Test User',
  email: 'test@example.com',
  phone: '01000000000',
  role: role,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Owner Auth & Ledger Guard Regression Tests', () {
    test('AuthProvider.isOwner ignores signup form userType when unauthenticated', () {
      final auth = AuthProvider(authService: _NoopAuthService());
      addTearDown(auth.dispose);
      auth.setUserType('owner');

      expect(auth.isAuthenticated, isFalse);
      expect(auth.userModel, isNull);
      expect(auth.isOwner, isFalse);
      expect(auth.isPlayer, isFalse);
    });

    testWidgets('OwnerLedgerScreen denies unauthenticated user even with form userType=owner', (tester) async {
      final auth = _ConfigurableAuthProvider(
        isAuthenticated: false,
        isInitializing: false,
        userModel: null,
      );
      addTearDown(auth.dispose);
      auth.setUserType('owner');

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: const MaterialApp(
            locale: Locale('en'),
            home: OwnerLedgerScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 6));

      expect(find.text('Access Denied'), findsOneWidget);
      expect(find.text('This section is restricted to stadium owners.'), findsOneWidget);
    });

    testWidgets('OwnerLedgerScreen denies authenticated player', (tester) async {
      final auth = _ConfigurableAuthProvider(
        isAuthenticated: true,
        isInitializing: false,
        supabaseUser: _fakeUser('player-1'),
        userModel: _fakeModel('player-1', 'player'),
      );
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: const MaterialApp(
            locale: Locale('en'),
            home: OwnerLedgerScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 6));

      expect(find.text('Access Denied'), findsOneWidget);
    });

    testWidgets('OwnerLedgerScreen shows verifying state during delayed role load and denies when resolved as player', (tester) async {
      final auth = _ConfigurableAuthProvider(
        isAuthenticated: true,
        isInitializing: true,
        supabaseUser: _fakeUser('user-delayed'),
        userModel: null,
      );
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: const MaterialApp(
            locale: Locale('en'),
            home: OwnerLedgerScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Verifying permissions'), findsOneWidget);
      expect(find.text('Access Denied'), findsNothing);

      auth.updateSession(
        isAuthenticated: true,
        isInitializing: false,
        supabaseUser: _fakeUser('user-delayed'),
        userModel: _fakeModel('user-delayed', 'player'),
      );
      await tester.pump(const Duration(seconds: 6));

      expect(find.text('Access Denied'), findsOneWidget);
    });

    testWidgets('NotificationUiHelper blocks non-owner ledger navigation and handles championship route error', (tester) async {
      final auth = _ConfigurableAuthProvider(
        isAuthenticated: true,
        isInitializing: false,
        supabaseUser: _fakeUser('player-2'),
        userModel: _fakeModel('player-2', 'player'),
      );
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
            locale: const Locale('en'),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => NotificationUiHelper.navigateToOwnerLedger(ctx),
                      child: const Text('Open Ledger'),
                    ),
                    ElevatedButton(
                      onPressed: () => NotificationUiHelper.navigateToChampionship(ctx, 'champ-123'),
                      child: const Text('Open Champ'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Ledger'));
      await tester.pump();
      expect(find.text('This section is restricted to stadium owners'), findsOneWidget);

      await tester.tap(find.text('Open Champ'));
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('Unable to open championship details right now'), findsOneWidget);
    });
  });
}
