import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/chat_repository.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/support_tickets_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  final currentUser = const User(
    id: 'fixture-person',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2027-01-01',
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tickets extends Fake implements ChatRepository {
  final submitted = <(String, String?, String?, String?)>[];

  @override
  Stream<List<Map<String, dynamic>>> streamSupportTickets(String userId) =>
      Stream.value(const []);

  @override
  Future<Map<String, dynamic>> createSupportTicket({
    required String subject,
    required String category,
    String? contextType,
    String? contextId,
    String? bookingId,
    String priority = 'normal',
  }) async {
    submitted.add((subject, contextType, contextId, bookingId));
    return {};
  }
}

void main() {
  for (final includeBooking in [false, true]) {
    testWidgets(
      'support only links the booking after explicit opt-in: $includeBooking',
      (tester) async {
        final auth = _Auth();
        addTearDown(auth.dispose);
        final repo = _Tickets();
        final booking = Booking(
          id: 'fixture-booking',
          ownerId: 'fixture-owner',
          stadiumId: 'fixture-stadium',
          stadiumName: 'Test pitch',
          createdByUserId: 'fixture-person',
          startTime: DateTime(2027, 2, 1, 18),
          endTime: DateTime(2027, 2, 1, 19),
          bookingType: BookingType.personal,
          isPrivate: true,
          rentBall: false,
          totalPrice: 100,
          paymentMethod: 'cash',
          status: BookingStatus.confirmed,
          createdAt: DateTime(2027, 1, 1),
        );
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              Provider<ChatRepository>.value(value: repo),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: SupportTicketsScreen(
                initialCategory: 'booking',
                contextBooking: booking,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        final checkbox = find.byType(CheckboxListTile);
        expect(tester.widget<CheckboxListTile>(checkbox).value, isFalse);
        if (includeBooking) await tester.tap(checkbox);
        await tester.enterText(
          find.byType(TextField),
          'A subject typed by the user',
        );
        final submit = find.byKey(const ValueKey('submit-support-ticket'));
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(repo.submitted, [
          (
            'A subject typed by the user',
            includeBooking ? 'booking' : null,
            includeBooking ? 'fixture-booking' : null,
            includeBooking ? 'fixture-booking' : null,
          ),
        ]);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      },
    );
  }
}
