import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/owner/widgets/documentation/doc_under_review_dialog.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_cancel_dialog.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets('checkout exit and verification notice fit in ${locale.languageCode}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 500);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      bool? discarded;
      var cancelCalls = 0;
      final ar = locale.languageCode == 'ar';
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: Scaffold(body: Builder(builder: (context) => Column(children: [
          TextButton(
            onPressed: () async {
              discarded = await PaymentCancelDialog.show(
                context: context, isChampionship: false, isArabic: ar,
                onConfirmCancel: (_) async { cancelCalls++; },
              );
            },
            child: const Text('Open checkout dialog'),
          ),
          TextButton(
            onPressed: () => showDocUnderReviewDialog(context),
            child: const Text('Open notice'),
          ),
        ]))),
      ));
      await tester.tap(find.text('Open checkout dialog'));
      await tester.pumpAndSettle();
      expect(tester.widget<AlertDialog>(find.byType(AlertDialog)).scrollable, isTrue);
      final continueCheckout = find.text(ar ? 'متابعة الدفع' : 'Continue Checkout');
      await tester.ensureVisible(continueCheckout);
      await tester.tap(continueCheckout);
      await tester.pumpAndSettle();
      expect(discarded, isFalse);
      expect(cancelCalls, 0);
      await tester.tap(find.text('Open notice'));
      await tester.pumpAndSettle();
      final ok = find.text(ar ? 'الذهاب إلى لوحة التحكم' : 'Go to Dashboard');
      await tester.ensureVisible(ok);
      await tester.tap(ok);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
