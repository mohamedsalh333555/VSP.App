import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/repositories/team_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/bookings_screen.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/booking_response_priority.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/pending_booking_card.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/player_booking_card.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

const fixtureUser = 'fixture-player';

class _Player extends ChangeNotifier implements AuthProvider {
  @override
  final currentUser = const User(
    id: fixtureUser,
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2000-01-01',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Teams extends TeamRepository {
  @override
  Future<Team?> getUserTeam(String userId) async => null;
}

class _Bookings extends ChangeNotifier implements BookingProvider {
  @override
  List<Booking> upcomingBookings = [];
  @override
  List<Booking> pendingBookings = [];
  @override
  List<Booking> historyBookings = [];
  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;

  @override
  void loadUserBookings(String userId) {}

  void publish(List<Booking> upcoming, {List<Booking> pending = const []}) {
    upcomingBookings = upcoming;
    pendingBookings = pending;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Booking _booking(
  String id,
  DateTime start, {
  String owner = fixtureUser,
  String proposal = 'none',
  bool hasEnd = true,
}) => Booking.fromMap({
  'stadium_name': 'Fixture ${id.toUpperCase()}',
  'stadium_id': 'fixture-pitch',
  'created_by_user_id': owner,
  'status': 'confirmed',
  'booking_type': 'personal',
  'total_price': 200.0,
  'start_time': start.toUtc().toIso8601String(),
  'end_time': start.add(const Duration(hours: 1)).toUtc().toIso8601String(),
  'reschedule_status': proposal,
  if (proposal != 'none')
    'proposed_start_time': start
        .add(const Duration(days: 1))
        .toUtc()
        .toIso8601String(),
  if (proposal != 'none' && hasEnd)
    'proposed_end_time': start
        .add(const Duration(days: 1, hours: 1))
        .toUtc()
        .toIso8601String(),
}, id);

void main() {
  setUpAll(loadJourneyFonts);
  test('only offers one future complete proposal to the player who booked', () {
    final now = DateTime(2027, 2, 12);
    final early = now.add(const Duration(hours: 2));
    final later = now.add(const Duration(hours: 4));
    final candidates = [
      _booking(
        'participant',
        early,
        owner: 'different-host',
        proposal: 'pending',
      ),
      _booking('expired', now, proposal: 'pending'),
      _booking('accepted', early, proposal: 'accepted'),
      _booking('incomplete', early, proposal: 'pending', hasEnd: false),
      _booking('later', later, proposal: 'pending'),
      _booking('earlier', early, proposal: 'pending'),
    ];
    expect(
      BookingResponsePriority.nextReschedule(
        candidates,
        userId: fixtureUser,
        now: now,
      )?.id,
      'earlier',
    );
    expect(
      BookingResponsePriority.nextReschedule(
        candidates,
        userId: null,
        now: now,
      ),
      isNull,
    );
  });

  for (final ar in [false, true]) {
    testWidgets('one due booking above five upcoming cards: ar=$ar', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final auth = _Player();
      final bookings = _Bookings();
      final start = DateTime.now().add(const Duration(days: 3));
      final ordinary = List.generate(5, (i) => _booking('regular-$i', start));
      final due = _booking('reply', start, proposal: 'pending');
      bookings.publish([...ordinary, due], pending: [due]);
      addTearDown(auth.dispose);
      addTearDown(bookings.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<BookingProvider>.value(value: bookings),
            Provider<TeamRepository>.value(value: _Teams()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: Locale(ar ? 'ar' : 'en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const BookingsScreen(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final priority = find.byKey(
        const ValueKey('booking-needs-response-reply'),
      );
      expect(priority.hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: priority, matching: find.byType(PlayerBookingCard)),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is PendingBookingCard &&
              widget.pendingBooking.id == 'reply',
        ),
        findsNothing,
      );
      bookings.publish([
        ...ordinary,
        _booking('reply', start, proposal: 'accepted'),
      ]);
      await tester.pumpAndSettle();
      expect(priority, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
