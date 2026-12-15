import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/utils/app_date_formatter.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/booking_confirmation_screen.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_bottom_bar.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_date_selector.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_slot_card.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _FixtureAuth extends ChangeNotifier implements AuthProvider {
  @override
  Null get currentUser => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureSlots extends ChangeNotifier implements BookingProvider {
  _FixtureSlots(this.booked);
  final Booking booked;

  @override
  Stream<List<Booking>> getBookingsForStadium(String stadiumId, DateTime date) {
    expect(stadiumId, booked.stadiumId);
    return Stream.value([
      if (DateUtils.isSameDay(booked.operationalDate, date)) booked,
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Booking selection disables taken slots, updates price and resets on date switch: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final now = DateTime.now();
        final day = AppDateFormatter.getOperationalDate(
          now,
        ).add(const Duration(days: 2));
        final bookedDate = DateTime(day.year, day.month, day.day, 18);
        final stadium = Stadium(
          id: 'fixture-stadium',
          name: 'Aswan Fixture Pitch',
          location: 'Aswan',
          imageUrl: '',
          type: 'Football',
          size: '5 vs 5',
          baths: 1,
          cafeteria: 0,
          playersPerTeam: 5,
          totalFieldCapacity: 10,
          area: 'Aswan',
          pricePerHour: 200,
          openingTime: '06:00 PM',
          closingTime: '09:00 PM',
        );
        final booked = Booking(
          id: 'taken-fixture',
          stadiumId: stadium.id,
          stadiumName: stadium.name,
          ownerId: 'fixture-owner',
          startTime: bookedDate,
          endTime: bookedDate.add(const Duration(minutes: 30)),
          operationalDate: day,
          bookingType: BookingType.personal,
          isPrivate: true,
          rentBall: false,
          totalPrice: 100,
          isPaid: true,
          paymentStatus: 'paid',
          paymentMethod: 'card',
          status: BookingStatus.confirmed,
          createdByUserId: 'fixture-player',
          createdAt: now,
        );
        final provider = _FixtureSlots(booked);
        final auth = _FixtureAuth();
        addTearDown(provider.dispose);
        addTearDown(auth.dispose);
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<BookingProvider>.value(value: provider),
            ],
            child: MaterialApp(
              locale: locale,
              theme: AppTheme.darkTheme,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: RepaintBoundary(key: captureKey, child: child!),
              ),
              home: BookingConfirmationScreen(
                stadium: stadium,
                selectedDate: day,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final footer = find.byType(BookingBottomBar);
        BookingBottomBar bar() => tester.widget<BookingBottomBar>(footer);
        final slots = find.byType(BookingSlotCard);
        expect(bar().isSlotSelected, isFalse);
        expect(tester.widget<BookingSlotCard>(slots.first).isBooked, isTrue);
        await tester.ensureVisible(slots.first);
        await tester.tap(slots.first);
        await tester.pumpAndSettle();
        expect(bar().isSlotSelected, isFalse);
        for (final index in [1, 2]) {
          final slot = slots.at(index);
          await tester.ensureVisible(slot);
          await tester.tap(slot);
          await tester.pumpAndSettle();
          expect(bar().isSlotSelected, isTrue);
          expect(bar().totalPrice, index * 100);
        }
        await captureJourney(
          tester,
          captureKey,
          'booking-slot-selection-$locale',
        );
        final daySelector = find.byType(BookingDateSelector);
        final next = find.descendant(
          of: daySelector,
          matching: find.text('${day.subtract(const Duration(days: 1)).day}'),
        );
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(bar().isSlotSelected, isFalse);
        expect(bar().totalPrice, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
