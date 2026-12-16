import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/owner/widgets/account/owner_payout_otp_dialog.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _AuthFixture extends ChangeNotifier implements AuthProvider {
  int reauthenticationRequests = 0;

  @override
  Null get currentUser => null;

  @override
  Future<bool> reauthenticateWithPassword(String password) async {
    reauthenticationRequests++;
    expect(password, 'fixture_wrong_password');
    return false;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      testWidgets(
        'payout authentication scrolls with keyboard: $locale $size',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final auth = _AuthFixture();
          addTearDown(auth.dispose);
          final ar = locale.languageCode == 'ar';
          bool? result;
          await tester.pumpWidget(
            ChangeNotifierProvider<AuthProvider>.value(
              value: auth,
              child: MaterialApp(
                theme: AppTheme.darkTheme,
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(1.5),
                    viewInsets: EdgeInsets.only(
                      bottom: size.height > 350 ? 240 : 120,
                    ),
                  ),
                  child: child!,
                ),
                home: Builder(
                  builder: (context) => Scaffold(
                    body: TextButton(
                      onPressed: () async =>
                          result = await OwnerPayoutOtpDialog.show(context),
                      child: const Text('Open fixture'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open fixture'));
          await tester.pumpAndSettle();
          final password = find.byType(TextField);
          await tester.ensureVisible(password);
          await tester.pumpAndSettle();
          await tester.enterText(password, 'fixture_wrong_password');
          await tester.pumpAndSettle();
          final verify = find.text(ar ? 'تحقق واحفظ' : 'Verify & Save');
          await tester.ensureVisible(verify);
          await tester.pumpAndSettle();
          await tester.tap(verify);
          await tester.pumpAndSettle();
          expect(auth.reauthenticationRequests, 1);
          expect(
            find.textContaining(
              ar ? 'لم يتم حفظ أي تعديل مالي' : 'No payout changes were saved',
            ),
            findsOneWidget,
          );
          final cancel = find.text(ar ? 'إلغاء' : 'Cancel');
          await tester.ensureVisible(cancel);
          await tester.pumpAndSettle();
          await tester.tap(cancel);
          await tester.pumpAndSettle();
          expect(result, isFalse);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
