import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/auth/screens/select_role_screen.dart';
import 'package:vsp_application/features/auth/screens/verify_email_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.5, 2.0]) {
        testWidgets('OTP and role fit: $locale, $width dp, $scale', (
          tester,
        ) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 568);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final ar = locale.languageCode == 'ar';
          Widget harness(Widget body, {bool keyboard = false}) => MaterialApp(
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            locale: locale,
            theme: AppTheme.darkTheme,
            home: body,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                viewInsets: keyboard
                    ? const EdgeInsets.only(bottom: 240)
                    : EdgeInsets.zero,
              ),
              child: child!,
            ),
          );

          await tester.pumpWidget(harness(const SelectRoleScreen()));
          await tester.pumpAndSettle();
          final login = find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().contains(
                  ar ? 'لديك حساب آخر' : 'Have another account',
                ),
          );
          expect(login, findsOneWidget);
          await tester.ensureVisible(login);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(
            harness(
              const VerifyEmailScreen(email: 'pitch-owner@example.test'),
              keyboard: true,
            ),
          );
          await tester.pumpAndSettle();
          final fields = find.byType(TextField);
          expect(fields, findsNWidgets(6));
          expect(tester.getTopLeft(fields.first).dx, greaterThanOrEqualTo(0));
          expect(tester.getTopRight(fields.last).dx, lessThanOrEqualTo(width));
          final verify = find.text(ar ? 'تأكيد الرمز' : 'Verify Code');
          await tester.ensureVisible(verify);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
