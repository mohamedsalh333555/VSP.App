import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_tokens.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_countdown_header.dart';

void main() {
  for (final isArabic in [true, false]) {
    testWidgets('checkout header fits 320px ${isArabic ? 'RTL' : 'LTR'}',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: PaymentCountdownHeader(
              remainingSeconds: 125,
              amountToPay: 300,
              totalAmountWithFees: 325.82,
              isChampionship: false,
              hasDeposit: false,
              currency: 'EGP',
              isArabic: isArabic,
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('02:05'), findsOneWidget);
      expect(find.text(isArabic ? '325.82 ج.م' : '325.82 EGP'),
          findsOneWidget);
    });
  }

  testWidgets('urgent countdown uses error token and tournament hides hold timer',
      (tester) async {
    Widget screen({required bool championship}) => MaterialApp(
          home: Scaffold(
            body: PaymentCountdownHeader(
              remainingSeconds: 59,
              amountToPay: 300,
              isChampionship: championship,
              hasDeposit: false,
              currency: 'EGP',
              isArabic: false,
            ),
          ),
        );
    await tester.pumpWidget(screen(championship: false));
    final timer = tester.widget<Text>(find.text('00:59'));
    expect(timer.style?.color, VSPColors.error);
    await tester.pumpWidget(screen(championship: true));
    expect(find.text('00:59'), findsNothing);
    expect(find.text('300 EGP'), findsOneWidget);
  });
}
