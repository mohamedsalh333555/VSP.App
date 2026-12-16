import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/pending_booking_card.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/reschedule_action_banner.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

Booking fixture({
  BookingStatus status = BookingStatus.pending,
  bool isPaid = false,
  DateTime? lockedUntil,
  bool hasPaymobOrder = false,
}) => Booking(
  id: 'mock_status_only',
  stadiumId: 'mock_pitch',
  stadiumName: 'Fixture pitch',
  ownerId: 'mock_owner',
  createdByUserId: 'mock_player',
  startTime: DateTime(2027, 1, 30, 13),
  endTime: DateTime(2027, 1, 30, 14),
  proposedStartTime: DateTime(2027, 1, 30, 15),
  createdAt: DateTime.now(),
  lockedUntil: lockedUntil,
  hasPaymobOrder: hasPaymobOrder,
  paymentMethod: 'card',
  bookingType: BookingType.personal,
  isPrivate: true,
  rentBall: false,
  totalPrice: 100,
  isPaid: isPaid,
  status: status,
);

class FixtureProvider extends ChangeNotifier implements BookingProvider {
  Booking? booking;
  bool acceptResult = true;
  bool? response;

  @override
  Future<Booking?> getBookingById(String bookingId) async => booking;

  @override
  Future<bool> respondToReschedule({
    required String bookingId,
    required bool accept,
  }) async {
    response = accept;
    return acceptResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget harness(FixtureProvider provider, Widget body, Locale locale) {
  return ChangeNotifierProvider<BookingProvider>.value(
    value: provider,
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: body),
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting());
  for (final ar in [false, true]) {
    final locale = Locale(ar ? 'ar' : 'en');
    testWidgets('paid-but-pending never claims a confirmed slot: $locale', (
      tester,
    ) async {
      final provider = FixtureProvider()..booking = fixture(isPaid: true);
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        harness(
          provider,
          PendingBookingCard(pendingBooking: fixture(), isArabic: ar),
          locale,
        ),
      );
      await tester.tap(find.text(ar ? 'استعلم ' : 'Check Status '));
      await tester.pumpAndSettle();
      expect(
        find.text(
          ar
              ? 'تم تسجيل دفعة، لكن الموعد غير مؤكد. لا تدفع مرة أخرى.'
              : 'A payment was recorded, but the slot is not confirmed. Do not pay again.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          ar ? 'تم تأكيد موعد الحجز.' : 'Your booking time is confirmed.',
        ),
        findsNothing,
      );
    });

    testWidgets(
      'resume refuses checkout when a payment was already recorded: $locale',
      (tester) async {
        final provider = FixtureProvider()..booking = fixture(isPaid: true);
        addTearDown(provider.dispose);
        await tester.pumpWidget(
          harness(
            provider,
            PendingBookingCard(pendingBooking: fixture(), isArabic: ar),
            locale,
          ),
        );
        await tester.tap(find.text(ar ? 'استكمل الدفع ' : 'Resume Checkout '));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(ar ? 'لا تدفع مرة أخرى' : 'Do not pay again'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('unsettled Paymob order does not reopen checkout: $locale', (
      tester,
    ) async {
      final provider = FixtureProvider()
        ..booking = fixture(hasPaymobOrder: true);
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        harness(
          provider,
          PendingBookingCard(pendingBooking: fixture(), isArabic: ar),
          locale,
        ),
      );
      await tester.tap(find.text(ar ? 'استكمل الدفع ' : 'Resume Checkout '));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(ar ? 'ما تدفعش تاني' : 'Do not pay again now'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('expired server hold cannot reopen payment: $locale', (
      tester,
    ) async {
      final provider = FixtureProvider()
        ..booking = fixture(
          lockedUntil: DateTime.now().subtract(const Duration(seconds: 1)),
        );
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        harness(
          provider,
          PendingBookingCard(pendingBooking: fixture(), isArabic: ar),
          locale,
        ),
      );
      await tester.tap(find.text(ar ? 'استكمل الدفع ' : 'Resume Checkout '));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(ar ? 'انتهت مهلة' : 'payment window ended'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'only confirmed outcome uses the booking confirmation label: $locale',
      (tester) async {
        final provider = FixtureProvider()
          ..booking = fixture(status: BookingStatus.confirmed);
        addTearDown(provider.dispose);
        await tester.pumpWidget(
          harness(
            provider,
            PendingBookingCard(pendingBooking: fixture(), isArabic: ar),
            locale,
          ),
        );
        await tester.tap(find.text(ar ? 'استعلم ' : 'Check Status '));
        await tester.pumpAndSettle();
        expect(
          find.text(
            ar ? 'تم تأكيد موعد الحجز.' : 'Your booking time is confirmed.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('declining a reschedule does not promise any refund: $locale', (
      tester,
    ) async {
      final provider = FixtureProvider();
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        harness(provider, RescheduleActionBanner(booking: fixture()), locale),
      );
      expect(
        find.textContaining(ar ? 'الموعد الحالي:' : 'Current time:'),
        findsOneWidget,
      );
      expect(
        find.textContaining(ar ? 'الموعد المقترح:' : 'Proposed time:'),
        findsOneWidget,
      );
      await tester.tap(find.text(ar ? 'رفض الموعد' : 'Decline new time'));
      await tester.pumpAndSettle();
      expect(provider.response, false);
      expect(
        find.text(ar ? 'تم رفض الموعد المقترح.' : 'Proposed time declined.'),
        findsOneWidget,
      );
      expect(find.textContaining(ar ? 'استرداد' : 'refund'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  }
}
