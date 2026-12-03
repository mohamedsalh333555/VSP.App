import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_card.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_models.dart';
import 'package:vsp_application/shared/widgets/vsp_surface_style.dart';

void main() {
  test('shared surfaces highlight only active controls without glow', () {
    final ordinary = VspSurfaceStyle.card();
    final selected = VspSurfaceStyle.card(selected: true);
    expect((ordinary.border! as Border).top.color, VSPDSSemanticColors.border);
    expect((selected.border! as Border).top.color, VSPDSSemanticColors.accent);
    expect(selected.boxShadow, isNull);
  });

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets(
      'shared booking slots stay tappable and legible in ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 680);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        int taps = 0;
        BookingSlotCard slot(
          int hour, {
          bool booked = false,
          bool past = false,
        }) {
          return BookingSlotCard(
            slotItem: TimeSlotItem(
              startTime: '$hour:00',
              endTime: '${hour + 1}:00',
              key: '$hour:00:00',
              startMinutes: hour * 60,
            ),
            isBooked: booked,
            isPast: past,
            isSelected: !booked && !past,
            isCurrentOngoing: false,
            isNextAvailable: false,
            isFirstOvernightSlot: false,
            nextDayName: '',
            onTap: () => taps++,
          );
        }

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Scaffold(
              body: Column(
                children: [
                  slot(18),
                  slot(19, booked: true),
                  slot(17, past: true),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Finder timeRange(String label) => find.byWidgetPredicate(
          (widget) => widget is Text && widget.semanticsLabel == label,
        );
        final available = timeRange('18:00 – 19:00');
        expect(
          tester.widget<Text>(available).textDirection,
          locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        await tester.tap(available);
        await tester.tap(timeRange('19:00 – 20:00'));
        await tester.tap(timeRange('17:00 – 18:00'));
        expect(taps, 1);
        expect(
          find.text(locale.languageCode == 'ar' ? 'محجوز' : 'Booked'),
          findsOneWidget,
        );
        expect(
          find.text(locale.languageCode == 'ar' ? 'منقضي' : 'Past'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
