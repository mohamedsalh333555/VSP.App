import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/services/notification/notification_ui_helper.dart';
import 'package:vsp_application/core/repositories/booking_repository.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/screens/owner_booking_notification_screen.dart';

class MockBookingRepo implements BookingRepository {
  final Booking? returnBooking;
  MockBookingRepo({this.returnBooking});
  String? requestedId;

  @override
  Future<Booking?> getBookingById(String id) async {
    requestedId = id;
    return returnBooking;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class NotificationOwnerAuth extends ChangeNotifier implements AuthProvider {
  NotificationOwnerAuth(this.userId);

  final String userId;

  @override
  bool get isOwner => true;

  @override
  User get currentUser => User(id: userId, appMetadata: const {},
      userMetadata: const {}, aud: 'authenticated', createdAt: '');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'notif_sound': false});
  });

  group('NotificationUiHelper Tests', () {
    testWidgets('showInAppAlert renders floating SnackBar with message details', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  NotificationUiHelper.showInAppAlert(
                    context: context,
                    message: const RemoteMessage(
                      notification: RemoteNotification(
                        title: 'Test Notification Title',
                        body: 'Test Notification Body Content',
                      ),
                      data: {'type': 'system'},
                    ),
                  );
                },
                child: const Text('Trigger Alert'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger Alert'));
      await tester.pump(); // Start animation
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Test Notification Title'), findsOneWidget);
      expect(find.text('Test Notification Body Content'), findsOneWidget);
    });

    testWidgets('navigateToChat and navigateToBooking gracefully handle null bookings', (tester) async {
      final mockRepo = MockBookingRepo(returnBooking: null);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  NotificationUiHelper.navigateToChat(context, 'invalid_id', repository: mockRepo);
                  NotificationUiHelper.navigateToBooking(context, 'invalid_id', repository: mockRepo);
                },
                child: const Text('Test Navigation'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Test Navigation'));
      await tester.pumpAndSettle();

      expect(find.text('Test Navigation'), findsOneWidget);
      expect(find.text('This booking is currently unavailable.'), findsOneWidget);
    });

    for (final ownsBooking in [true, false]) {
      testWidgets('owner notification opens only the referenced owner booking: $ownsBooking',
          (tester) async {
        final booking = Booking(
          id: 'booking-fixture-02',
          stadiumId: 'pitch-02',
          stadiumName: 'Second Pitch',
          ownerId: 'owner-02',
          startTime: DateTime(2026, 12, 20, 19),
          endTime: DateTime(2026, 12, 20, 20),
          bookingType: BookingType.personal,
          isPrivate: true,
          rentBall: false,
          totalPrice: 200,
          paymentMethod: 'paymob',
          status: BookingStatus.cancelled,
          createdByUserId: 'player-02',
          createdAt: DateTime(2026, 12, 1),
        );
        final repo = MockBookingRepo(returnBooking: booking);
        final auth = NotificationOwnerAuth(ownsBooking ? 'owner-02' : 'owner-01');
        addTearDown(auth.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => NotificationUiHelper.navigateToBooking(
                      context, booking.id, repository: repo,
                    ),
                    child: const Text('Open booking notification'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open booking notification'));
        await tester.pumpAndSettle();

        expect(repo.requestedId, booking.id);
        if (ownsBooking) {
          expect(find.byType(OwnerBookingNotificationScreen), findsOneWidget);
          expect(find.text('Second Pitch'), findsOneWidget);
          final screen = tester.widget<OwnerBookingNotificationScreen>(
            find.byType(OwnerBookingNotificationScreen),
          );
          expect(screen.booking.id, booking.id);
          expect(find.text('Booking reference'), findsOneWidget);
          expect(find.text('Cancelled'), findsOneWidget);
        } else {
          expect(find.byType(OwnerBookingNotificationScreen), findsNothing);
          expect(find.text('Second Pitch'), findsNothing);
          expect(find.text('This booking is currently unavailable.'), findsOneWidget);
        }
      });
    }
  });
}
