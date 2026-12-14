import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/providers/stadium_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/utils/app_date_formatter.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/screens/owner_bookings_screen.dart';
import 'package:vsp_application/features/owner/widgets/bookings/owner_time_slot_row.dart';
import 'package:vsp_application/features/player/screens/global_search_screen.dart';
import 'package:vsp_application/features/player/screens/player_booking_details_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/dialogs/vsp_sign_out_dialog.dart';

Widget _app(Locale locale, Widget home) => MaterialApp(
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: AppTheme.darkTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: const TextScaler.linear(1.6)),
    child: child!,
  ),
  home: home,
);

class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  User get currentUser => const User(
    id: 'owner-fixture',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2000-01-01',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BookingData extends ChangeNotifier implements BookingProvider {
  @override
  final List<Booking> userBookings = _ownerScheduleFixture();

  static List<Booking> _ownerScheduleFixture() {
    final day = AppDateFormatter.getOperationalDate(DateTime.now());
    return [
      for (final (hour, paid) in [(8, true), (9, false)])
        Booking(
          id: 'owner-booking-$hour',
          stadiumId: 'stadium-fixture',
          stadiumName: 'Aswan Community Football Development Stadium',
          ownerId: 'owner-fixture',
          startTime: day.add(Duration(hours: hour)),
          endTime: day.add(Duration(hours: hour + 1)),
          operationalDate: day,
          bookingType: BookingType.team,
          playerTeamName: 'Aswan Football Team',
          isPrivate: true,
          rentBall: false,
          totalPrice: 200,
          depositPaid: paid ? 0 : 80,
          isPaid: paid,
          paymentStatus: paid ? 'paid' : 'partially_paid',
          paymentMethod: 'card',
          status: BookingStatus.confirmed,
          createdByUserId: 'player-fixture',
          createdAt: day,
        ),
    ];
  }

  @override
  Future<void> loadOwnerBookings(
    String ownerId, {
    List<String>? stadiumIds,
    bool forceRefresh = false,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StadiumData extends ChangeNotifier implements StadiumProvider {
  @override
  final stadiums = [
    Stadium(
      id: 'stadium-fixture',
      name: 'Aswan Community Football Development Stadium',
      location: 'Aswan',
      imageUrl: '',
      type: 'Football',
      size: '5 vs 5',
      baths: 0,
      cafeteria: 0,
      playersPerTeam: 5,
      totalFieldCapacity: 10,
      pricePerHour: 200,
      area: 'Aswan',
      openingTime: '08:00 AM',
      closingTime: '09:00 PM',
    ),
  ];

  @override
  void listenToOwnerStadiums(String ownerId, {bool forceRefresh = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    final ar = locale.languageCode == 'ar';

    for (final isOwner in [false, true]) {
      testWidgets(
        'Profile confirmation fits and returns choice: $locale owner=$isOwner',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 500);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          bool? confirmed;
          await tester.pumpWidget(
            _app(
              locale,
              Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () async => confirmed =
                        await showVspSignOutDialog(context, isOwner: isOwner),
                    child: const Text('Show confirmation'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Show confirmation'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.text(ar ? 'إلغاء' : 'Cancel'));
          await tester.pumpAndSettle();
          expect(confirmed, isFalse);
          await tester.tap(find.text('Show confirmation'));
          await tester.pumpAndSettle();
          await tester.tap(
            find.widgetWithText(FilledButton, ar ? 'تسجيل الخروج' : 'Log Out'),
          );
          await tester.pumpAndSettle();
          expect(confirmed, isTrue);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'Owner schedule renders on a narrow screen and opens the calendar: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = _Auth();
        final bookings = _BookingData();
        final stadiums = _StadiumData();
        addTearDown(auth.dispose);
        addTearDown(bookings.dispose);
        addTearDown(stadiums.dispose);
        await tester.pumpWidget(
          _app(
            locale,
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                ChangeNotifierProvider<BookingProvider>.value(value: bookings),
                ChangeNotifierProvider<StadiumProvider>.value(value: stadiums),
              ],
              child: const OwnerBookingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OwnerTimeSlotRow), findsWidgets);
        expect(
          find.text(ar ? 'مدفوع بالكامل' : 'Paid in Full'),
          findsOneWidget,
        );
        final remaining = find.byWidgetPredicate(
          (widget) => widget is Text && (widget.data?.contains('120') ?? false),
        );
        final slots = find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        );
        await tester.scrollUntilVisible(
          remaining.hitTestable(),
          110,
          scrollable: slots,
        );
        await tester.pumpAndSettle();
        expect(remaining, findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('owner-bookings-calendar')));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Booking details opens scrollable report and cancels without submitting: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 620);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final day = DateTime(2027, 2, 1, 19);
        await tester.pumpWidget(
          _app(
            locale,
            PlayerBookingDetailsScreen(
              booking: Booking(
                id: 'booking-fixture',
                stadiumId: 'stadium-fixture',
                stadiumName: ar
                    ? 'ملعب أسوان الرياضي التجريبي'
                    : 'Aswan Community Stadium',
                ownerId: 'owner-fixture',
                startTime: day,
                endTime: day.add(const Duration(hours: 1)),
                bookingType: BookingType.team,
                isPrivate: true,
                rentBall: false,
                totalPrice: 200,
                paymentMethod: 'card',
                status: BookingStatus.confirmed,
                createdByUserId: 'player-fixture',
                createdAt: day,
                isPaid: true,
                paymentStatus: 'paid',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final report = find.text(
          ar ? 'الإبلاغ عن مشكلة بالملعب/المالك' : 'Report Stadium/Owner Issue',
        );
        await tester.scrollUntilVisible(report.hitTestable(), 160);
        await tester.pumpAndSettle();
        await tester.tap(report);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 265);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        expect(
          tester.widget<AlertDialog>(find.byType(AlertDialog)).scrollable,
          isTrue,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.widgetWithText(TextButton, ar ? 'إلغاء' : 'Cancel'),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Search invite dialog fits above the keyboard: $locale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 600);
      tester.view.viewInsets = const FakeViewPadding(bottom: 265);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(_app(locale, const GlobalSearchScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, ar ? 'فتح' : 'Open'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.widgetWithText(TextButton, ar ? 'إلغاء' : 'Cancel'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
