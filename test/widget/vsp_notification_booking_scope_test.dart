import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/booking_repository.dart';
import 'package:vsp_application/core/services/notification/notification_ui_helper.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

class _Session extends ChangeNotifier implements AuthProvider {
  _Session(this.id);
  String id;
  @override
  bool get isOwner => true;
  @override
  User get currentUser => User(
    id: id,
    aud: 'authenticated',
    appMetadata: const {},
    userMetadata: const {},
    createdAt: '2027-01-01',
  );
  void switchTo(String next) {
    id = next;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BookingSource implements BookingRepository {
  int calls = 0;
  final result = Completer<Booking?>();
  @override
  Future<Booking?> getBookingById(String bookingId) {
    expect(bookingId, 'specific-booking');
    calls++;
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Booking _booking({
  String id = 'specific-booking',
  String ownerId = 'owner-1',
  String rescheduleStatus = '',
}) => Booking(
  id: id,
  ownerId: ownerId,
  stadiumId: 'fixture-stadium',
  stadiumName: 'Exact private booking fixture',
  startTime: DateTime(2027, 2, 1, 18),
  endTime: DateTime(2027, 2, 1, 19),
  bookingType: BookingType.personal,
  isPrivate: true,
  rentBall: false,
  createdByUserId: 'player-1',
  totalPrice: 125,
  paymentMethod: 'cash',
  status: BookingStatus.confirmed,
  rescheduleStatus: rescheduleStatus,
  createdAt: DateTime(2027, 1, 25),
);

Widget _harness(_Session auth, _BookingSource repo, {String locale = 'en'}) {
  return ChangeNotifierProvider<AuthProvider>.value(
    value: auth,
    child: MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => NotificationUiHelper.navigateToBooking(
              context,
              'specific-booking',
              repository: repo,
              isRescheduleRequest: true,
            ),
            child: const Text('Open fixture'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('unread action items sort before information and read items', () {
    AppNotification row(String type, bool read) => AppNotification(
      id: type,
      type: type,
      title: '',
      body: '',
      isRead: read,
      createdAt: DateTime(2027),
    );
    expect(
      NotificationUiHelper.inboxPriority(row('match_result_pending', false)),
      0,
    );
    expect(NotificationUiHelper.inboxPriority(row('payout', false)), 1);
    expect(
      NotificationUiHelper.inboxPriority(row('reschedule_request', true)),
      2,
    );
  });

  for (final locale in ['ar', 'en']) {
    testWidgets(
      'owner opens this booking once and sees current request state: $locale',
      (tester) async {
        final auth = _Session('owner-1');
        final repo = _BookingSource();
        addTearDown(auth.dispose);
        await tester.pumpWidget(_harness(auth, repo, locale: locale));
        await tester.tap(find.text('Open fixture'));
        await tester.tap(find.text('Open fixture'));
        expect(repo.calls, 1);
        repo.result.complete(_booking(rescheduleStatus: 'accepted'));
        await tester.pumpAndSettle();
        expect(find.text('Exact private booking fixture'), findsOneWidget);
        final close = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextButton),
        );
        await tester.tap(close);
        await tester.pumpAndSettle();
        expect(find.text('Exact private booking fixture'), findsNothing);
        expect(
          find.text(
            locale == 'ar'
                ? 'تم التعامل مع الطلب'
                : 'This request has already been handled',
          ),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets(
    'switching accounts while loading never renders the old booking',
    (tester) async {
      final auth = _Session('owner-1');
      final repo = _BookingSource();
      addTearDown(auth.dispose);
      await tester.pumpWidget(_harness(auth, repo));
      await tester.tap(find.text('Open fixture'));
      auth.switchTo('owner-2');
      repo.result.complete(_booking());
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Exact private booking fixture'), findsNothing);
    },
  );

  for (final ownerMatches in [true, false]) {
    testWidgets(
      'an unrelated record never opens (owner matches: $ownerMatches)',
      (tester) async {
        final auth = _Session('owner-1');
        final booking = ownerMatches
            ? _booking(id: 'other-booking')
            : _booking(ownerId: 'owner-2');
        final repo = _BookingSource()..result.complete(booking);
        addTearDown(auth.dispose);
        await tester.pumpWidget(_harness(auth, repo));
        await tester.tap(find.text('Open fixture'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.text('Booking details are not available right now'),
          findsOneWidget,
        );
      },
    );
  }
}
