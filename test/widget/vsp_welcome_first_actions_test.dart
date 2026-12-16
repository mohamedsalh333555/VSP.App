import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/language_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/ui/tokens/vsp_tokens.dart';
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

  for (final ar in [true, false]) {
    for (final size in const [Size(390, 844), Size(320, 568), Size(568, 320)]) {
      testWidgets(
        'all welcome slides keep their original art frame: ar=$ar $size',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetPadding);

          final auth = _AuthFixture();
          final language = _LanguageFixture(ar);
          addTearDown(auth.dispose);
          addTearDown(language.dispose);

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                ChangeNotifierProvider<LanguageProvider>.value(value: language),
              ],
              child: MaterialApp(
                home: const WelcomeScreen(),
                theme: AppTheme.darkTheme,
                locale: Locale(ar ? 'ar' : 'en'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(
                      size.width == 390 ? 1.0 : 1.6,
                    ),
                  ),
                  child: child!,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final pageView = find.byType(PageView);
          final controller = tester.widget<PageView>(pageView).controller!;
          for (var i = 0; i < 3; i++) {
            controller.jumpToPage(i);
            await tester.pumpAndSettle();
            final art = find.byWidgetPredicate(
              (widget) =>
                  widget is Image &&
                  widget.image is AssetImage &&
                  (widget.image as AssetImage).assetName ==
                      'assets/images/welcome_onboarding_${3 - i}.jpg',
            );
            expect(art, findsOneWidget);
            final frame = tester.getRect(art);
            final originalFraction = i == 2
                ? (size.height < 700 ? 0.37 : 0.46)
                : 0.52;
            expect(frame.top, closeTo(0, 0.01));
            expect(frame.width, closeTo(size.width, 0.01));
            expect(
              frame.height,
              closeTo(
                (size.height * originalFraction).clamp(160.0, 480.0),
                0.01,
              ),
            );
            expect(tester.widget<Image>(art).fit, BoxFit.cover);
            final artStack = find
                .ancestor(of: art, matching: find.byType(Stack))
                .first;
            final mask = find.descendant(
              of: artStack,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Container &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration as BoxDecoration).gradient
                        is LinearGradient,
              ),
            );
            expect(mask, findsOneWidget);
            expect(tester.getRect(mask), frame);
            final fade =
                (tester.widget<Container>(mask).decoration as BoxDecoration)
                        .gradient!
                    as LinearGradient;
            expect(fade.begin, Alignment.topCenter);
            expect(fade.end, Alignment.bottomCenter);
            expect(fade.stops, [0.0, 0.3, 0.75, 1.0]);
            expect(fade.colors, [
              VSPColors.black80,
              Colors.transparent,
              VSPColors.background.withValues(alpha: 0.5),
              VSPColors.background,
            ]);

            for (final key in [
              'welcome-owner',
              'welcome-player',
              'welcome-login',
            ]) {
              final action = find.byKey(ValueKey(key));
              expect(action.hitTestable(), findsOneWidget);
              expect(tester.getTopLeft(action).dy, greaterThan(frame.bottom));
            }
            final slide = find.byKey(PageStorageKey('welcome-slide-$i'));
            final contentScroll = find.descendant(
              of: slide,
              matching: find.byType(Scrollable),
            );
            expect(contentScroll, findsOneWidget);
            final position = tester
                .state<ScrollableState>(contentScroll)
                .position;
            if (size.height < 700) {
              final l10n = AppLocalizations.of(tester.element(pageView))!;
              final description = find.text(
                [
                  l10n.welcomePage1Subtitle,
                  l10n.welcomePage2Subtitle,
                  l10n.welcomePage3Subtitle,
                ][i],
              );
              expect(description, findsOneWidget);
              if (position.maxScrollExtent > 0) {
                position.jumpTo(position.maxScrollExtent);
                await tester.pumpAndSettle();
              }
              expect(
                tester.getBottomLeft(description).dy,
                lessThan(
                  tester
                      .getTopLeft(find.byKey(const ValueKey('welcome-owner')))
                      .dy,
                ),
              );
              position.jumpTo(0);
              await tester.pumpAndSettle();
            }
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }
}
