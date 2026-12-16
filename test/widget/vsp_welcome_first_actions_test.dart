import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/language_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/auth/screens/welcome_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _AuthFixture extends ChangeNotifier implements AuthProvider {
  String? selectedRole;

  @override
  String? get errorMessage => null;

  @override
  void setUserType(String type) => selectedRole = type;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LanguageFixture extends ChangeNotifier implements LanguageProvider {
  @override
  final bool isArabic;
  _LanguageFixture(this.isArabic);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final ar in [true, false]) {
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      testWidgets(
        'first slide offers login and both account routes: ar=$ar $size',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);

          final auth = _AuthFixture();
          final language = _LanguageFixture(ar);
          final router = GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const WelcomeScreen()),
              for (final (route, label) in [
                ('/login', 'login fixture'),
                ('/create-account-player', 'player fixture'),
                ('/create-account-owner', 'owner fixture'),
              ])
                GoRoute(
                  path: route,
                  builder: (_, _) => Scaffold(body: Text(label)),
                ),
            ],
          );
          addTearDown(auth.dispose);
          addTearDown(language.dispose);
          addTearDown(router.dispose);

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                ChangeNotifierProvider<LanguageProvider>.value(value: language),
              ],
              child: MaterialApp.router(
                routerConfig: router,
                theme: AppTheme.darkTheme,
                locale: Locale(ar ? 'ar' : 'en'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.6)),
                  child: child!,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.widget<PageView>(find.byType(PageView)).controller!.page,
            0,
          );
          for (final (key, label, role) in [
            ('welcome-login', 'login fixture', null),
            ('welcome-player', 'player fixture', 'player'),
            ('welcome-owner', 'owner fixture', 'owner'),
          ]) {
            final target = find.byKey(ValueKey(key));
            expect(target.hitTestable(), findsOneWidget);
            await tester.tap(target);
            await tester.pumpAndSettle();
            expect(find.text(label), findsOneWidget);
            expect(auth.selectedRole, role);
            router.pop();
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
