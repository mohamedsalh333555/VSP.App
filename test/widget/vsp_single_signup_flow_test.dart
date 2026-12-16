import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/navigation/app_router.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/language_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/ui/tokens/vsp_tokens.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/features/auth/screens/signup_screen.dart';
import 'package:vsp_application/features/auth/widgets/social_auth_buttons_row.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/vsp_terms_checkbox.dart';
import 'package:vsp_application/shared/widgets/vsp_auth_header.dart';

import 'vsp_journey_capture.dart';

class _AuthFixture extends ChangeNotifier implements AuthProvider {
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
  void setUserType(String type) => userType = type;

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
    for (final owner in [true, false]) {
      testWidgets('welcome opens one role-specific signup: ar=$ar owner=$owner', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 568);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final auth = _AuthFixture();
        final language = _LanguageFixture(ar);
        final router = AppRouter.createRouter(
          auth,
          GlobalKey<NavigatorState>(),
        );
        router.go('/welcome');
        addTearDown(router.dispose);
        addTearDown(auth.dispose);
        addTearDown(language.dispose);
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
        await tester.tap(
          find.byKey(ValueKey(owner ? 'welcome-owner' : 'welcome-player')),
        );
        await tester.pumpAndSettle();

        final signup = find.byType(SignupScreen);
        expect(tester.widget<SignupScreen>(signup).isOwner, owner);
        expect(auth.userType, owner ? 'owner' : 'player');
        final l10n = AppLocalizations.of(tester.element(signup))!;
        final header = find.byType(VSPAuthHeader);
        final title = find.text(l10n.createNewAccount);
        final subtitle = find.text(
          owner ? l10n.registerOwnerSubtitle : l10n.registerPlayerSubtitle,
        );
        final socialActions = find.byType(SocialAuthButtonsRow);
        expect(socialActions, findsOneWidget);
        expect(
          tester.getTopLeft(title).dy - tester.getBottomLeft(header).dy,
          closeTo(VSPSpacing.xxxl, 0.01),
          reason:
              'The preserved heading should not move to make room for added actions.',
        );
        expect(
          tester.getTopLeft(socialActions).dy,
          greaterThan(tester.getBottomLeft(subtitle).dy),
        );
        final login = find.widgetWithText(TextButton, l10n.login);
        expect(login.hitTestable(), findsOneWidget);
        expect(
          tester
              .widget<VSPTermsCheckbox>(find.byType(VSPTermsCheckbox))
              .isOwner,
          owner,
        );
        final fields = find.byType(TextField);
        expect(fields, findsNWidgets(6));
        await tester.ensureVisible(fields.first);
        await tester.enterText(fields.first, 'Example');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        final submit = find.text(l10n.createAccount);
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.widget<TextField>(fields.first).controller!.text,
          'Example',
        );
        expect(find.byType(SignupScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  }
}
