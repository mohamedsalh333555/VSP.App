import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_card.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_models.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_method_selector.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_countdown_header.dart';
import 'package:vsp_application/features/owner/widgets/add_stadium/add_stadium_step_indicator.dart';

void main() {
  for (final ar in [true, false]) {
    testWidgets('Booking and checkout fit 320px with larger text: $ar', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Widget host(Widget child) => MaterialApp(
        locale: Locale(ar ? 'ar' : 'en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, content) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: content!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: Padding(
          padding: const EdgeInsets.all(20),
          child: child,
        ))),
      );
      var taps = 0;
      Widget slot({bool booked = false, bool past = false}) => BookingSlotCard(
        slotItem: TimeSlotItem(startTime: '09:00 PM', endTime: '10:00 PM', key: 'slot', startMinutes: 1260),
        isBooked: booked,
        isPast: past,
        isSelected: false,
        isCurrentOngoing: false,
        isNextAvailable: !booked && !past,
        isFirstOvernightSlot: false,
        nextDayName: '',
        onTap: () => taps++,
      );
      await tester.pumpWidget(host(slot()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(BookingSlotCard));
      expect(taps, 1);
      await tester.pumpWidget(host(slot(booked: true)));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BookingSlotCard));
      expect(taps, 1);
      await tester.pumpWidget(host(slot(past: true)));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BookingSlotCard));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(host(PaymentMethodSelector(isArabic: ar)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Paymob'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(host(PaymentCountdownHeader(
        remainingSeconds: 125,
        amountToPay: 300,
        isChampionship: false,
        hasDeposit: false,
        currency: 'EGP',
        isArabic: ar,
      )));
      await tester.pumpAndSettle();
      expect(find.text(ar ? 'المبلغ قبل رسوم الدفع' : 'Amount before payment fees'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(host(const AddStadiumStepIndicator(currentStep: 1, isEditing: false)));
      await tester.pumpAndSettle();
      expect(find.text(ar ? 'الخدمات · الخطوة 2 من 3' : 'Features · Step 2 of 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
