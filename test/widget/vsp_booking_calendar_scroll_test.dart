import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_calendar_modal.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  setUpAll(() => initializeDateFormatting());
  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      testWidgets('calendar last day stays reachable: $locale $size', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final now = DateTime.now();
        final first = DateTime(now.year, now.month + 1, 1);
        final last = DateTime(first.year, first.month + 1, 0);
        DateTime? result;
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showBookingCalendarModal(
                    context: context,
                    initialDate: first,
                    onDateSelected: (v) => result = v,
                  ),
                  child: const Text('Open fixture calendar'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open fixture calendar'));
        await tester.pumpAndSettle();
        final day = find.byKey(ValueKey('booking-calendar-day-${last.day}'));
        expect(day, findsOneWidget);
        await tester.ensureVisible(day);
        await tester.pumpAndSettle();
        expect(day.hitTestable(), findsOneWidget);
        await tester.tap(day);
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(Dialog));
        final apply = find.text(AppLocalizations.of(context)!.apply);
        await tester.ensureVisible(apply);
        await tester.pumpAndSettle();
        await tester.tap(apply);
        await tester.pumpAndSettle();
        expect(result, last);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
