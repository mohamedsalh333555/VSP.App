import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/widgets/quick_phone_booking_modal.dart';
import 'package:vsp_application/features/player/widgets/team_profile/team_matchup_invite_modal.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/vsp_adaptive_date_picker.dart';

import 'vsp_journey_capture.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadJourneyFonts();
  });

  const pitch = 'Aswan pitch';
  const fixtureCode = 'AB1234';
  // Work paired comparison index; height matches the original frame.
  for (final (id, scene, lang, width, height, scale) in const [
    (744, 'phone', 'ar', 320, 568, 1.0),
    (745, 'phone', 'ar', 320, 568, 1.5),
    (747, 'phone', 'ar', 360, 800, 2.0),
    (752, 'phone', 'en', 320, 568, 1.0),
    (753, 'phone', 'en', 320, 568, 1.5),
    (755, 'phone', 'en', 360, 800, 2.0),
    (808, 'team-invite', 'ar', 320, 568, 1.0),
    (809, 'team-invite', 'ar', 320, 568, 1.5),
    (811, 'team-invite', 'ar', 360, 800, 2.0),
    (814, 'team-invite', 'ar', 568, 320, 1.0),
    (816, 'team-invite', 'en', 320, 568, 1.0),
    (817, 'team-invite', 'en', 320, 568, 1.5),
    (819, 'team-invite', 'en', 360, 800, 2.0),
    (822, 'team-invite', 'en', 568, 320, 1.0),
    (355, 'date', 'ar', 568, 320, 1.0),
    (359, 'date', 'en', 568, 320, 1.0),
  ]) {
    testWidgets('Work pixel row $id: $scene $lang ${width}x$height ${scale}x', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width.toDouble(), height.toDouble());
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final ar = lang == 'ar';
      final nav = GlobalKey<NavigatorState>();
      final day = DateTime(2027, 1, 12, 19);
      final stadium = Stadium(
        id: 'fixture-pitch',
        name: pitch,
        location: 'Aswan',
        imageUrl: '',
        type: 'Football',
        size: '5 vs 5',
        baths: 1,
        cafeteria: 0,
        playersPerTeam: 5,
        totalFieldCapacity: 10,
        area: 'Aswan',
        pricePerHour: 312,
      );
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          theme: AppTheme.darkTheme,
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  switch (scene) {
                    case 'phone':
                      QuickPhoneBookingModal.show(
                        context,
                        stadium: stadium,
                        date: day,
                        slotTime: '19:00',
                        startTime: day,
                        endTime: day.add(const Duration(hours: 1)),
                        defaultPrice: 312,
                      );
                    case 'team-invite':
                      showTeamMatchupInviteModal(context, fixtureCode);
                    default:
                      showVSPAdaptiveDatePicker(
                        context,
                        minYear: 1940,
                        maxYear: 2016,
                      );
                  }
                },
                child: const Text('Open Work fixture'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Work fixture'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      Finder action;
      if (scene == 'phone') {
        expect(find.text(pitch), findsOneWidget);
        action = find.text(
          ar ? 'تأكيد الحجز الفوري' : 'Confirm Instant Booking',
        );
      } else if (scene == 'team-invite') {
        expect(find.text(fixtureCode), findsOneWidget);
        action = find.text(ar ? 'تم' : 'Done');
      } else {
        expect(find.byType(CalendarDatePicker), findsOneWidget);
        final years = find.textContaining(RegExp(r'^(2016|٢٠١٦)$'));
        expect(years, findsWidgets);
        action = years.last;
      }
      expect(action, findsOneWidget);
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      expect(action.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      nav.currentState!.pop();
      await tester.pumpAndSettle();
    });
  }
}
