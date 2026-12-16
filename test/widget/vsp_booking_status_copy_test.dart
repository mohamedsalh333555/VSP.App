import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/repositories/booking/booking_cancellation_preview.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/pending_booking_card.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/player_booking_cancel_dialog.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/reschedule_action_banner.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

Booking fixture({
  BookingStatus status = BookingStatus.pending,
  bool isPaid = false,
  DateTime? lockedUntil,
  bool hasPaymobOrder = false,
  String paymentStatus = 'pending',
  double? refundAmount,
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
  paymentStatus: paymentStatus,
  refundAmount: refundAmount,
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
  Booking? afterCancellation;
  int cancellationCalls = 0;
  BookingCancellationPreview preview = BookingCancellationPreview.unavailable;

  @override
  Future<BookingCancellationPreview> previewPlayerCancellation(
    String bookingId,
  ) async => preview;

  @override
  Future<bool> cancelBooking(String bookingId) async {
    expect(bookingId, 'mock_status_only');
    cancellationCalls++;
    booking = afterCancellation;
    return true;
  }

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
    testWidgets(
      'do not cancel a pending slot until confirmed and rechecked: $locale',
      (tester) async {
        final pending = fixture();
        final provider = FixtureProvider()..booking = pending;
        addTearDown(provider.dispose);
        await tester.pumpWidget(
          harness(
            provider,
            PendingBookingCard(pendingBooking: pending, isArabic: ar),
            locale,
          ),
        );
        final release = find.text(ar ? 'تحرير الموعد' : 'Release slot');
        final confirm = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(ar ? 'حرّر الموعد' : 'Release slot'),
        );

        await tester.tap(release);
        await tester.pumpAndSettle();
        expect(provider.cancellationCalls, 0);
        await tester.tap(find.text(ar ? 'احتفظ بالموعد' : 'Keep slot'));
        await tester.pumpAndSettle();
        expect(provider.cancellationCalls, 0);

        await tester.tap(release);
        await tester.pumpAndSettle();
        provider.booking = fixture(hasPaymobOrder: true);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(provider.cancellationCalls, 0);
        expect(
          find.textContaining(ar ? 'تعذّر تأكيد' : 'Could not confirm'),
          findsOneWidget,
        );

        provider.booking = pending;
        await tester.tap(release);
        await tester.pumpAndSettle();
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(provider.cancellationCalls, 1);
        expect(find.byType(AlertDialog), findsNothing);
      },
    );

    testWidgets('cancellation preview quotes only eligible bookings: $locale', (
      tester,
    ) async {
      final booking = fixture(status: BookingStatus.confirmed, isPaid: true);
      final provider = FixtureProvider()
        ..booking = booking
        ..preview = BookingCancellationPreview(
          CancellationEligibility.eligible,
          cairoDeadline: DateTime.utc(2027, 1, 30, 7),
          confirmedPaidMinor: 10475,
          notRefundedMinor: 500,
          refundKind: CancellationRefundKind.gatewayPrincipal,
          estimatedRefundMinor: 9975,
        );
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        harness(
          provider,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => PlayerBookingCancelDialog.show(context, booking),
              child: const Text('Preview fixture'),
            ),
          ),
          locale,
        ),
      );
      await tester.tap(find.text('Preview fixture'));
      await tester.pumpAndSettle();
      expect(find.textContaining('99.75'), findsOneWidget);
      expect(
        find.textContaining(ar ? 'بتوقيت القاهرة' : 'Cairo time'),
        findsOneWidget,
      );
      expect(provider.cancellationCalls, 0);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.pop();
      await tester.pumpAndSettle();

      provider.preview = const BookingCancellationPreview(
        CancellationEligibility.outsideWindow,
      );
      await tester.tap(find.text('Preview fixture'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          ar ? 'فترة إلغاء الحجز انتهت.' : 'The cancellation window has ended.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('99.75'), findsNothing);
      expect(find.text(ar ? 'إلغاء' : 'Cancel'), findsNothing);
      expect(provider.cancellationCalls, 0);
      navigator.pop();
      await tester.pumpAndSettle();
    });

    for (final refund in ['refund_pending', 'refunded', 'unpaid', 'unknown']) {
      testWidgets(
        'cancellation displays only the authoritative refund state: $locale $refund',
        (tester) async {
          final start = fixture(
            status: BookingStatus.confirmed,
            isPaid: true,
            paymentStatus: 'paid',
          );
          final provider = FixtureProvider()..booking = start;
          if (refund != 'unknown') {
            provider.afterCancellation = fixture(
              status: BookingStatus.cancelled,
              paymentStatus: refund,
              refundAmount: 29.75,
            );
          }
          addTearDown(provider.dispose);
          await tester.pumpWidget(
            harness(
              provider,
              Builder(
                builder: (ctx) => TextButton(
                  onPressed: () => PlayerBookingCancelDialog.show(ctx, start),
                  child: const Text('Open cancel fixture'),
                ),
              ),
              locale,
            ),
          );
          await tester.tap(find.text('Open cancel fixture'));
          await tester.pumpAndSettle();
          expect(find.textContaining('29.75'), findsNothing);
          final action = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(ar ? 'إلغاء' : 'Cancel'),
          );
          await tester.tap(action);
          await tester.pumpAndSettle();
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpAndSettle();
          expect(provider.cancellationCalls, 1);
          if (refund == 'refunded') {
            expect(find.textContaining('29.75'), findsOneWidget);
          } else {
            expect(find.textContaining('29.75'), findsNothing);
          }
          if (refund == 'refund_pending') {
            expect(
              find.textContaining(ar ? 'قيد المعالجة' : 'being processed'),
              findsOneWidget,
            );
          }
          expect(
            find.textContaining(ar ? 'أيام عمل' : 'business days'),
            findsNothing,
          );
        },
      );
    }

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
