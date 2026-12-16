import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/navigation/app_router.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/auth/screens/login_screen.dart';
import 'package:vsp_application/features/auth/screens/select_role_screen.dart';
import 'package:vsp_application/features/auth/screens/signup_screen.dart';
import 'package:vsp_application/features/auth/screens/verify_email_screen.dart';
import 'package:vsp_application/features/auth/widgets/login_footer.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _FixtureAuth extends ChangeNotifier implements AuthProvider {
  @override
  String? userType;

  @override
  bool get isInitializing => false;
  @override
  bool get isAuthenticated => false;
  @override
  bool get isGhostUser => false;
  @override
  bool get isOwner => false;
  @override
  bool get hasDataFetchError => false;
  @override
  UserModel? get userModel => null;
  @override
  String? get errorMessage => null;
  @override
  String get governorate => 'Aswan';

  @override
  void setUserType(String value) => userType = value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _scaler(
  BuildContext context,
  Widget? child,
  double scale,
  double keyboard,
) => MediaQuery(
  data: MediaQuery.of(context).copyWith(
    textScaler: TextScaler.linear(scale),
    viewInsets: EdgeInsets.only(bottom: keyboard),
  ),
  child: child!,
);

void _configure(WidgetTester tester, int width, int height) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width.toDouble(), height.toDouble());
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  setUpAll(loadJourneyFonts);
  // "Pixel comparison" index, locale, width, height, scale, original route.
  for (final (id, lang, width, height, scale, route) in const [
    (97, 'ar', 320, 568, 1.5, '/login'),
    (103, 'en', 320, 568, 1.5, '/login'),
    (377, 'ar', 360, 800, 2.0, '/login'),
    (381, 'en', 360, 800, 2.0, '/login'),
    (187, 'en', 320, 568, 1.5, '/create-account-player'),
    (437, 'en', 360, 800, 2.0, '/create-account-player'),
    (199, 'en', 320, 568, 1.5, '/create-account-owner'),
    (445, 'en', 360, 800, 2.0, '/create-account-owner'),
    (469, 'en', 360, 800, 2.0, '/signup-player'),
    (477, 'en', 360, 800, 2.0, '/signup-owner'),
  ]) {
    testWidgets('Work pixel row $id: $route $lang ${width}x$height ${scale}x', (
      tester,
    ) async {
      _configure(tester, width, height);
      final auth = _FixtureAuth();
      final router = AppRouter.createRouter(auth, GlobalKey<NavigatorState>());
      router.go(route);
      addTearDown(auth.dispose);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.darkTheme,
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => _scaler(context, child, scale, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (route == '/login') {
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(TextField), findsNWidgets(2));
        final signUp = find.descendant(
          of: find.byType(LoginFooter),
          matching: find.byType(TextButton),
        );
        await tester.ensureVisible(signUp);
        expect(signUp.hitTestable(), findsOneWidget);
        await tester.tap(signUp);
        await tester.pumpAndSettle();
        expect(
          find.text(lang == 'ar' ? 'صاحب ملعب' : 'Stadium Owner'),
          findsOneWidget,
        );
      } else {
        final form = find.byType(SignupScreen);
        expect(
          tester.widget<SignupScreen>(form).isOwner,
          route.endsWith('owner'),
        );
        expect(find.byType(TextField), findsNWidgets(6));
        final submitLabel = AppLocalizations.of(
          tester.element(form),
        )!.createAccount;
        final submit = find.text(submitLabel);
        await tester.ensureVisible(submit);
        expect(submit.hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  // The synthetic keyboard uses the 240-dp inset already used in auth tests.
  for (final (id, scene, lang, width, height, scale, keyboard) in const [
    (120, 'otp', 'ar', 320, 568, 1.0, 0.0),
    (121, 'otp', 'ar', 320, 568, 1.5, 0.0),
    (122, 'otp', 'ar', 360, 800, 1.0, 0.0),
    (123, 'otp', 'ar', 390, 844, 1.0, 0.0),
    (124, 'otp', 'ar', 430, 932, 1.0, 0.0),
    (126, 'otp', 'en', 320, 568, 1.0, 0.0),
    (127, 'otp', 'en', 320, 568, 1.5, 0.0),
    (128, 'otp', 'en', 360, 800, 1.0, 0.0),
    (392, 'otp', 'ar', 320, 568, 1.0, 240.0),
    (393, 'otp', 'ar', 360, 800, 2.0, 0.0),
    (394, 'otp', 'ar', 390, 844, 1.0, 240.0),
    (396, 'otp', 'en', 320, 568, 1.0, 240.0),
    (397, 'otp', 'en', 360, 800, 2.0, 0.0),
    (217, 'role', 'ar', 320, 568, 1.5, 0.0),
    (222, 'role', 'en', 320, 568, 1.0, 0.0),
    (223, 'role', 'en', 320, 568, 1.5, 0.0),
    (456, 'role', 'ar', 320, 568, 1.0, 240.0),
    (457, 'role', 'ar', 360, 800, 2.0, 0.0),
    (459, 'role', 'ar', 568, 320, 1.0, 0.0),
    (460, 'role', 'en', 320, 568, 1.0, 240.0),
    (461, 'role', 'en', 360, 800, 2.0, 0.0),
    (463, 'role', 'en', 568, 320, 1.0, 0.0),
  ]) {
    testWidgets(
      'Work pixel row $id: $scene $lang ${width}x$height ${scale}x, inset $keyboard',
      (tester) async {
        _configure(tester, width, height);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) =>
                _scaler(context, child, scale, keyboard),
            home: scene == 'otp'
                ? const VerifyEmailScreen(email: 'player@example.invalid')
                : const SelectRoleScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (scene == 'otp') {
          final fields = find.byType(TextField);
          expect(fields, findsNWidgets(6));
          for (final field in fields.evaluate()) {
            final box = field.renderObject! as RenderBox;
            expect(box.localToGlobal(Offset.zero).dx, greaterThanOrEqualTo(0));
            expect(
              box.localToGlobal(Offset(box.size.width, 0)).dx,
              lessThanOrEqualTo(width),
            );
          }
          final verify = find.text(
            lang == 'ar' ? 'تأكيد الرمز' : 'Verify Code',
          );
          await tester.ensureVisible(verify);
          expect(verify.hitTestable(), findsOneWidget);
        } else {
          final login = find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().contains(
                  lang == 'ar' ? 'لديك حساب آخر' : 'Have another account',
                ),
          );
          expect(login, findsOneWidget);
          final loginButton = find.ancestor(
            of: login,
            matching: find.byType(TextButton),
          );
          expect(loginButton, findsOneWidget);
          await tester.ensureVisible(loginButton);
          await tester.pumpAndSettle();
          expect(loginButton.hitTestable(), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
