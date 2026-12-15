import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/notification_repository.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/providers/stadium_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/utils/app_date_formatter.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/screens/owner_bookings_screen.dart';
import 'package:vsp_application/features/owner/screens/owner_dashboard_screen.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/owner_today_pitch_schedule_card.dart';
import 'package:vsp_application/features/owner/widgets/bookings/owner_time_slot_row.dart';
import 'package:vsp_application/features/owner/widgets/booking_sheet/booking_sheet_time_stadium_card.dart';
import 'package:vsp_application/features/player/screens/bookings_screen.dart';
import 'package:vsp_application/features/player/screens/global_search_screen.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/player_booking_card.dart';
import 'package:vsp_application/features/player/screens/player_booking_details_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/dialogs/vsp_sign_out_dialog.dart';

import 'vsp_journey_capture.dart';

Widget _app(Locale locale, Widget home, {GlobalKey? captureKey}) => MaterialApp(
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: AppTheme.darkTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: const TextScaler.linear(1.6)),
    child: captureKey == null
        ? child!
        : RepaintBoundary(key: captureKey, child: child!),
  ),
  home: home,
);

class _Auth extends ChangeNotifier implements AuthProvider {
  _Auth({this.useOwnerIdentity = true});

  final bool useOwnerIdentity;

  @override
  User? get currentUser => !useOwnerIdentity
      ? null
      : const User(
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
  _BookingData({List<Booking>? fixture})
    : userBookings = fixture ?? _ownerScheduleFixture();

  @override
  final List<Booking> userBookings;

  @override
  List<Booking> get upcomingBookings => userBookings;

  @override
  List<Booking> get historyBookings => const [];

  @override
  List<Booking> get pendingBookings => const [];

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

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

class _DashboardAuth extends _Auth {
  _DashboardAuth() : super(useOwnerIdentity: false);

  @override
  final userModel = UserModel(
    uid: 'owner-fixture',
    email: 'owner@example.invalid',
    role: 'owner',
    name: 'Fixture Pitch Owner',
  );
}

class _DashboardNotifications extends NotificationRepository {
  @override
  Stream<int> getUnreadNotificationCount(String userId) => Stream.value(0);
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    final ar = locale.languageCode == 'ar';

    testWidgets(
      'Owner dashboard opens the current slot and schedule: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final now = DateTime.now();
        final auth = _DashboardAuth();
        final stadiums = _StadiumData();
        final bookingData = _BookingData(
          fixture: [
            Booking(
              id: 'owner-current-fixture',
              stadiumId: stadiums.stadiums.single.id,
              stadiumName: stadiums.stadiums.single.name,
              ownerId: 'owner-fixture',
              startTime: now.subtract(const Duration(minutes: 20)),
              endTime: now.add(const Duration(minutes: 40)),
              operationalDate: AppDateFormatter.getOperationalDate(now),
              bookingType: BookingType.team,
              playerTeamName: 'Fixture Football Team',
              isPrivate: true,
              rentBall: false,
              totalPrice: 200,
              isPaid: true,
              paymentStatus: 'paid',
              paymentMethod: 'card',
              status: BookingStatus.confirmed,
              createdByUserId: 'player-fixture',
              createdAt: now,
            ),
          ],
        );
        addTearDown(auth.dispose);
        addTearDown(stadiums.dispose);
        addTearDown(bookingData.dispose);
        final captureKey = GlobalKey();
        int? tab;
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<StadiumProvider>.value(value: stadiums),
              ChangeNotifierProvider<BookingProvider>.value(value: bookingData),
              Provider<NotificationRepository>(
                create: (_) => _DashboardNotifications(),
              ),
            ],
            child: _app(
              locale,
              OwnerDashboardScreen(onNavigateTab: (next) => tab = next),
              captureKey: captureKey,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OwnerTodayPitchScheduleCard), findsOneWidget);
        final payout = find.widgetWithText(
          ElevatedButton,
          ar ? 'طلب تحصيل' : 'Request payout',
        );
        expect(tester.widget<ElevatedButton>(payout).onPressed, isNull);
        await captureJourney(tester, captureKey, 'owner-dashboard-top-$locale');
        final team = find.text('Fixture Football Team');
        await tester.ensureVisible(team);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await captureJourney(tester, captureKey, 'owner-dashboard-$locale');
        await tester.tap(team);
        await tester.pumpAndSettle();
        expect(find.byType(BookingSheetTimeStadiumCard), findsOneWidget);
        final extend = find.text(ar ? 'تمديد (+30د)' : 'Extend (+30m)');
        expect(extend.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await captureJourney(
          tester,
          captureKey,
          'owner-dashboard-current-slot-$locale',
        );
        final nav = tester.state<NavigatorState>(find.byType(Navigator));
        nav.pop();
        await tester.pumpAndSettle();
        final all = find.text(ar ? 'عرض الكل' : 'View All');
        await tester.ensureVisible(all);
        await tester.tap(all);
        expect(tab, 3);
        expect(tester.takeException(), isNull);
      },
    );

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
      'Owner schedule opens booked slot and calendar on narrow screen: $locale',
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
        await tester.tap(remaining.hitTestable().first);
        await tester.pumpAndSettle();
        expect(find.byType(OwnerBookingSheet), findsOneWidget);
        final timeCard = tester.widget<BookingSheetTimeStadiumCard>(
          find.byType(BookingSheetTimeStadiumCard),
        );
        if (ar) {
          expect(timeCard.formattedTime, contains(RegExp(r'[؀-ۿ]')));
          expect(timeCard.formattedTime, isNot(contains(RegExp(r'AM|PM'))));
        } else {
          expect(timeCard.formattedTime, contains(RegExp(r'AM|PM')));
        }
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(OwnerBookingSheet), findsNothing);
        await tester.tap(find.byKey(const ValueKey('owner-bookings-calendar')));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Player booking card opens details and can cancel the report: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 620);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final day = DateTime.now().add(const Duration(days: 3));
        final booking = Booking(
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
        );
        // Supply only synthetic display data; skip the live team-membership
        // fetch and never submit a report.
        final auth = _Auth(useOwnerIdentity: false);
        final bookings = _BookingData(fixture: [booking]);
        addTearDown(auth.dispose);
        addTearDown(bookings.dispose);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<BookingProvider>.value(value: bookings),
            ],
            child: _app(locale, const BookingsScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final card = find.byType(PlayerBookingCard);
        expect(card, findsOneWidget);
        await tester.tap(
          find.descendant(of: card, matching: find.text(booking.stadiumName)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(PlayerBookingDetailsScreen), findsOneWidget);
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
        tester.view.resetViewInsets();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(BookingsScreen), findsOneWidget);
        expect(find.byType(PlayerBookingCard), findsOneWidget);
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
