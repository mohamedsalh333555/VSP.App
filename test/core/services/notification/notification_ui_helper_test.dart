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

class MockBookingRepo implements BookingRepository {
  final Booking? returnBooking;
  int calls = 0;
  MockBookingRepo({this.returnBooking});

  @override
  Future<Booking?> getBookingById(String id) async {
    calls++;
    return returnBooking;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NotificationIdentity extends ChangeNotifier implements AuthProvider {
  @override
  final currentUser = const User(
    id: 'notification-owner',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2027-01-01',
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'notif_sound': false});
  });

  group('NotificationUiHelper Tests', () {
    for (final allowed in [true, false]) {
      testWidgets(
        'only the scoped recipient sees foreground details: $allowed',
        (tester) async {
          final auth = _NotificationIdentity();
          addTearDown(auth.dispose);
          await tester.pumpWidget(
            ChangeNotifierProvider<AuthProvider>.value(
              value: auth,
              child: MaterialApp(
                home: Scaffold(
                  body: Builder(
                    builder: (context) => ElevatedButton(
                      onPressed: () {
                        NotificationUiHelper.showInAppAlert(
                          context: context,
                          message: RemoteMessage(
                            notification: const RemoteNotification(
                              title: 'Test Notification Title',
                              body: 'Test Notification Body Content',
                            ),
                            data: {
                              'type': 'system',
                              'recipient_user_id': allowed
                                  ? 'notification-owner'
                                  : 'other-account',
                            },
                          ),
                        );
                      },
                      child: const Text('Trigger Alert'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Trigger Alert'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            find.text('Test Notification Title'),
            allowed ? findsOneWidget : findsNothing,
          );
          expect(
            find.text('Test Notification Body Content'),
            allowed ? findsOneWidget : findsNothing,
          );
        },
      );
    }

    testWidgets('notification navigation does not query without a session', (
      tester,
    ) async {
      final mockRepo = MockBookingRepo(returnBooking: null);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  NotificationUiHelper.navigateToChat(
                    context,
                    'invalid_id',
                    repository: mockRepo,
                  );
                  NotificationUiHelper.navigateToBooking(
                    context,
                    'invalid_id',
                    repository: mockRepo,
                  );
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
      expect(mockRepo.calls, 0);
    });
  });
}
