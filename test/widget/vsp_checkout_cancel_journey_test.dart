import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/services/paymob_service.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/payment_gateway_screen.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_countdown_header.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_breakdown_card.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_security_footer.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_verification_modal.dart';
import 'package:vsp_application/core/utils/vsp_financial_formatter.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/vsp_back_button.dart';

import 'vsp_journey_capture.dart';

class _NoSession extends ChangeNotifier implements AuthProvider {
  @override
  Null get currentUser => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoBookingWrites extends ChangeNotifier implements BookingProvider {
  @override
  Future<Booking?> createBooking(BookingDraft draft, String userId) async {
    fail('A checkout UI fixture must not create a booking.');
  }

  @override
  Future<Booking?> getBookingById(String bookingId) async {
    fail('A checkout UI fixture must not query a booking.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReadOnlyPaymentStatus extends ChangeNotifier implements BookingProvider {
  _ReadOnlyPaymentStatus(this.booking);
  Booking booking;
  int reads = 0;

  @override
  Future<Booking?> getBookingById(String bookingId) async {
    expect(bookingId, booking.id);
    reads++;
    return booking;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(loadJourneyFonts);
  testWidgets(
    'resume an existing gateway order and wait for server-confirmed failure',
    (tester) async {
      final auth = _NoSession();
      final now = DateTime.now();
      final draft = BookingDraft(
        stadiumId: 'fixture-stadium',
        stadiumName: 'Fixture Pitch',
        ownerId: 'fixture-owner',
        startTime: now.add(const Duration(days: 1)),
        endTime: now.add(const Duration(days: 1, hours: 1)),
        bookingType: BookingType.personal,
        isPrivate: true,
        rentBall: false,
        totalPrice: 200,
      );
      final pending =
          Booking.fromDraft(
            id: 'mock_checkout_order_exists',
            draft: draft,
            userId: 'fixture-player',
            status: BookingStatus.pending,
          ).copyWith(
            hasPaymobOrder: true,
            lockedUntil: now.add(const Duration(minutes: 2)),
          );
      final bookings = _ReadOnlyPaymentStatus(pending);
      addTearDown(auth.dispose);
      addTearDown(bookings.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<BookingProvider>.value(value: bookings),
            Provider<CheckoutFeePolicyLoader>.value(value: () async => null),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: PaymentGatewayScreen(
              bookingDraft: draft,
              existingBookingId: pending.id,
              existingBooking: pending,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PaymentVerificationModal), findsOneWidget);

      bookings.booking = pending.copyWith(
        status: BookingStatus.cancelled,
        paymentStatus: 'failed',
      );
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      expect(bookings.reads, greaterThan(0));
      expect(find.byType(PaymentVerificationModal), findsNothing);
      expect(
        find.textContaining(
          'The server confirmed that payment did not complete',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<PaymentSecurityFooter>(find.byType(PaymentSecurityFooter))
            .canProceed,
        isFalse,
      );
    },
  );

  for (final expired in [false, true]) {
    testWidgets(
      'ordinary checkout initializes from server lock: expired=$expired',
      (tester) async {
        final auth = _NoSession();
        final bookings = _NoBookingWrites();
        addTearDown(auth.dispose);
        addTearDown(bookings.dispose);
        final now = DateTime.now();
        final draft = BookingDraft(
          stadiumId: 'fixture-stadium',
          stadiumName: 'Fixture Pitch',
          ownerId: 'fixture-owner',
          startTime: now.add(const Duration(days: 1)),
          endTime: now.add(const Duration(days: 1, hours: 1)),
          bookingType: BookingType.personal,
          isPrivate: true,
          rentBall: false,
          totalPrice: 200,
        );
        final booking = Booking.fromDraft(
          id: 'mock_checkout_deadline',
          draft: draft,
          userId: 'fixture-player',
          status: BookingStatus.pending,
        ).copyWith(lockedUntil: now.add(Duration(seconds: expired ? -1 : 90)));
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<BookingProvider>.value(value: bookings),
              Provider<CheckoutFeePolicyLoader>.value(value: () async => null),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: PaymentGatewayScreen(
                bookingDraft: draft,
                existingBookingId: booking.id,
                existingBooking: booking,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final header = tester.widget<PaymentCountdownHeader>(
          find.byType(PaymentCountdownHeader),
        );
        expect(
          header.remainingSeconds,
          expired ? equals(0) : inInclusiveRange(85, 90),
        );
        expect(
          tester
              .widget<PaymentSecurityFooter>(find.byType(PaymentSecurityFooter))
              .canProceed,
          !expired,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Synthetic pending checkout shows total and supports stay or leave: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = _NoSession();
        final bookingProvider = _NoBookingWrites();
        addTearDown(auth.dispose);
        addTearDown(bookingProvider.dispose);
        final captureKey = GlobalKey();
        final now = DateTime.now();
        final start = DateTime(now.year + 1, 12, 28, 23, 59);
        final end = start.add(const Duration(hours: 1));
        final draft = BookingDraft(
          stadiumId: 'fixture-stadium',
          stadiumName: 'Aswan Fixture Pitch',
          stadiumImageUrl: '',
          ownerId: 'fixture-owner',
          startTime: start,
          endTime: end,
          bookingType: BookingType.personal,
          isPrivate: true,
          rentBall: false,
          totalPrice: 200,
        );
        // The coordinator explicitly skips realtime and lock release for mock IDs.
        final pending = Booking(
          id: 'mock_checkout_only',
          stadiumId: draft.stadiumId,
          stadiumName: draft.stadiumName,
          ownerId: draft.ownerId,
          startTime: start,
          endTime: end,
          bookingType: BookingType.personal,
          isPrivate: true,
          rentBall: false,
          totalPrice: 200,
          status: BookingStatus.pending,
          paymentMethod: 'card',
          createdByUserId: 'fixture-player',
          createdAt: now,
        );
        const policy = PaymobFeePolicy(
          vspRate: 0.05,
          gatewayRate: 0.024,
          fixedGatewayFee: 3,
          vspAppliesToCash: false,
          paymobAppliesToElectronic: true,
        );
        var feeRequests = 0;
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<BookingProvider>.value(
                value: bookingProvider,
              ),
              Provider<CheckoutFeePolicyLoader>.value(
                value: () async => ++feeRequests == 1 ? null : policy,
              ),
            ],
            child: MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: RepaintBoundary(key: captureKey, child: child!),
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PaymentGatewayScreen(
                          bookingDraft: draft,
                          existingBookingId: pending.id,
                          existingBooking: pending,
                        ),
                      ),
                    ),
                    child: const Text('Open checkout fixture'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open checkout fixture'));
        await tester.pumpAndSettle();
        final checkout = find.byType(PaymentGatewayScreen);
        final header = find.byType(PaymentCountdownHeader);
        expect(checkout, findsOneWidget);
        final ar = locale.languageCode == 'ar';
        expect(
          tester.widget<PaymentCountdownHeader>(header).totalAmountWithFees,
          isNull,
        );
        expect(find.text('${start.year}/12/28'), findsOneWidget);
        expect(find.text(ar ? '11:59 م' : '11:59 PM'), findsOneWidget);
        final retry = find.text(ar ? 'إعادة المحاولة' : 'Retry');
        await tester.ensureVisible(retry);
        await tester.tap(retry);
        await tester.pumpAndSettle();
        expect(feeRequests, 2);
        final total = policy.total(200);
        expect(
          tester.widget<PaymentCountdownHeader>(header).totalAmountWithFees,
          total,
        );
        final breakdownTotal = find.descendant(
          of: find.byType(PaymentBreakdownCard),
          matching: find.text(
            VSPFinancialFormatter.formatCurrency(
              total,
              isArabic: ar,
              decimals: 2,
            ),
          ),
        );
        expect(breakdownTotal, findsOneWidget);
        expect(
          tester
              .widget<PaymentSecurityFooter>(find.byType(PaymentSecurityFooter))
              .totalAmount,
          total,
        );
        await tester.ensureVisible(header);
        await tester.pumpAndSettle();
        await captureJourney(tester, captureKey, 'pending-checkout-$locale');
        final back = find.byType(VSPBackButton);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await captureJourney(
          tester,
          captureKey,
          'checkout-cancel-dialog-$locale',
        );
        await tester.tap(find.text(ar ? 'متابعة الدفع' : 'Continue Checkout'));
        await tester.pumpAndSettle();
        expect(checkout, findsOneWidget);
        await tester.tap(back);
        await tester.pumpAndSettle();
        await tester.tap(find.text(ar ? 'الرجوع للخلف' : 'Go Back'));
        await tester.pumpAndSettle();
        expect(checkout, findsNothing);
        expect(find.text('Open checkout fixture'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
