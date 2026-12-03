import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/owner_operational_finance_card.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_card.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_models.dart';
import 'package:vsp_application/shared/widgets/vsp_surface_style.dart';
import 'package:vsp_application/features/player/widgets/my_team/team_overview_card.dart';

void main() {
  test('surface uses neutral framing except for active selection', () {
    final ordinary = VspSurfaceStyle.card();
    final selected = VspSurfaceStyle.card(selected: true);
    expect((ordinary.border! as Border).top.color, VSPDSSemanticColors.border);
    expect((selected.border! as Border).top.color, VSPDSSemanticColors.accent);
    expect(selected.boxShadow, isNull);
  });

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets('slot and finance survive narrow ${locale.languageCode}',
        (tester) async {
      final isArabic = locale.languageCode == 'ar';
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      int taps = 0;
      BookingSlotCard slot(bool booked) => BookingSlotCard(
            slotItem: TimeSlotItem(
              startTime: booked ? '19:00' : '18:00',
              endTime: booked ? '20:00' : '19:00',
              key: booked ? 'booked' : 'open',
              startMinutes: booked ? 1140 : 1080,
            ),
            isBooked: booked,
            isPast: false,
            isSelected: !booked,
            isCurrentOngoing: false,
            isNextAvailable: false,
            isFirstOvernightSlot: false,
            nextDayName: '',
            onTap: () => taps++,
          );

      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.25),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [
              slot(false),
              slot(true),
              OwnerOperationalFinanceCard(
                collectedOnline: 0,
                onlineHeld: 0,
                availableBalance: 20,
                isProOwner: true,
                isArabic: isArabic,
                balanceKnown: false,
                dailyKnown: false,
                onOpenLedger: () {},
                onOpenPayoutHistory: () {},
                onRequestPayout: () => fail('Unknown balance cannot be withdrawn'),
              ),
            ]),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('18:00 – 19:00'));
      await tester.tap(find.text('19:00 – 20:00'));
      expect(taps, 1);
      expect(find.text(isArabic ? 'محجوز' : 'Booked'), findsOneWidget);
      final button = find.widgetWithText(
        ElevatedButton,
        isArabic ? 'طلب تحصيل' : 'Request payout',
      );
      expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  if (Platform.environment['VSP_CAPTURE_DESIGN_PILOT'] == 'true') {
    setUpAll(() async {
      for (final family in ['Tajawal', 'Poppins']) {
        final loader = FontLoader(family);
        for (final weight in ['Regular', 'Medium', 'Bold']) {
          loader.addFont(rootBundle.load('assets/fonts/$family-$weight.ttf'));
        }
        await loader.load();
      }
    });

    for (final locale in [const Locale('ar'), const Locale('en')]) {
      testWidgets('capture actual Flutter pilot components in ${locale.languageCode}',
          (tester) async {
        tester.view.physicalSize = const Size(390, 360);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final ar = locale.languageCode == 'ar';

        final frames = <String, (String, Widget)>{
          '01-booking': (
            ar ? 'اختيار الموعد' : 'Choose a time',
            Column(children: [
              for (final selected in [true, false])
                BookingSlotCard(
                  slotItem: TimeSlotItem(
                    startTime: selected ? '18:00' : '19:00',
                    endTime: selected ? '19:00' : '20:00',
                    key: selected ? '18:00' : '19:00',
                    startMinutes: selected ? 1080 : 1140,
                  ),
                  isBooked: !selected,
                  isPast: false,
                  isSelected: selected,
                  isCurrentOngoing: false,
                  isNextAvailable: false,
                  isFirstOvernightSlot: false,
                  nextDayName: '',
                  onTap: () {},
                ),
            ]),
          ),
          '02-owner': (
            ar ? 'التشغيل اليومي' : 'Operations',
            OwnerOperationalFinanceCard(
              collectedOnline: 300,
              availableBalance: 285,
              isProOwner: true,
              isArabic: ar,
              onOpenLedger: () {},
              onOpenPayoutHistory: () {},
              onRequestPayout: () {},
            ),
          ),
          '03-team': (
            ar ? 'فريقي' : 'My team',
            TeamOverviewCard(
              name: ar ? 'نجوم أسوان' : 'Aswan Stars',
              logoUrl: null,
              members: 7,
              wins: 8,
              titles: 1,
              isArabic: ar,
            ),
          ),
        };

        for (final entry in frames.entries) {
          const frame = ValueKey('vsp-review-frame');
          await tester.pumpWidget(MaterialApp(
            locale: locale,
            theme: AppTheme.darkTheme,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: RepaintBoundary(
              key: frame,
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(VSPDSSpacing.pageHorizontal),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(entry.value.$1, style: VSPDSTypography.headlineSmall),
                      const SizedBox(height: VSPDSSpacing.md),
                      entry.value.$2,
                    ],
                  ),
                ),
              ),
            ),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(find.byKey(frame), matchesGoldenFile(
            'pilot-previews/${locale.languageCode}-${entry.key}.png',
          ));
        }
      });
    }
  }
}
