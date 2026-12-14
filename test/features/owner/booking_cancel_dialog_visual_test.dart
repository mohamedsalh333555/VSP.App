import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/owner/widgets/booking_sheet/booking_sheet_cancel_dialog.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets('deposit dialog fits 320px and preserves decision in ${locale.languageCode}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 500);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      ManualBookingCancelDecision? decision;
      final ar = locale.languageCode == 'ar';
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () async => decision = await BookingSheetCancelDialog.showManualDepositOptions(
            context: context, depositAmount: 300, isArabic: ar,
          ),
          child: const Text('Open'),
        ))),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
      final option = find.text(ar ? 'تم رد العربون للعميل' : 'Refund Deposit to Client');
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(decision, ManualBookingCancelDecision.refund);
    });
  }
}
