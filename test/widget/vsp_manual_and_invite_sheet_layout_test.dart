import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/widgets/quick_phone_booking_modal.dart';
import 'package:vsp_application/features/player/widgets/add_player_sheet.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadJourneyFonts();
  });

  for (final ar in [true, false]) {
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      testWidgets(
        'manual booking and team invite remain reachable: ar=$ar $size',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final navigator = GlobalKey<NavigatorState>();
          final now = DateTime.now();
          final pitch = Stadium(
            id: 'fixture-field',
            name: ar
                ? 'ملعب المركز الرياضي الكبير لكرة القدم في أسوان'
                : 'A Very Long Stadium Name for the Football Booking Fixture',
            location: 'Aswan',
            governorate: 'Aswan',
            imageUrl: '',
            type: 'Football',
            size: '5 vs 5',
            isVerified: true,
            baths: 1,
            cafeteria: 0,
            playersPerTeam: 5,
            totalFieldCapacity: 10,
            area: 'Aswan',
            pricePerHour: 120,
          );
          bool added = false;
          await tester.pumpWidget(
            MaterialApp(
              navigatorKey: navigator,
              theme: AppTheme.darkTheme,
              locale: Locale(ar ? 'ar' : 'en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.5),
                  viewInsets: EdgeInsets.only(
                    bottom: size.height > 350 ? 210 : 110,
                  ),
                ),
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        onPressed: () => QuickPhoneBookingModal.show(
                          context,
                          stadium: pitch,
                          date: now,
                          slotTime: '18:00',
                          startTime: now.add(const Duration(hours: 2)),
                          endTime: now.add(const Duration(hours: 3)),
                          defaultPrice: 120,
                        ),
                        child: const Text('Open fixture manual'),
                      ),
                      TextButton(
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => AddPlayerSheet(
                            onPlayerAdded: (_) => added = true,
                          ),
                        ),
                        child: const Text('Open fixture invite'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Open fixture manual'));
          await tester.pumpAndSettle();
          expect(find.text(pitch.name), findsOneWidget);
          final action = find.text(
            ar ? 'تأكيد الحجز الفوري' : 'Confirm Instant Booking',
          );
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          navigator.currentState!.pop();
          await tester.pumpAndSettle();

          await tester.tap(find.text('Open fixture invite'));
          await tester.pumpAndSettle();
          expect(
            find.text(ar ? 'إضافة لاعب للفريق' : 'Add Team Member'),
            findsOneWidget,
          );
          await tester.ensureVisible(find.byType(TextField));
          await tester.pumpAndSettle();
          expect(find.byType(TextField).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          navigator.currentState!.pop();
          await tester.pumpAndSettle();
          expect(added, isFalse);
        },
      );
    }
  }
}
