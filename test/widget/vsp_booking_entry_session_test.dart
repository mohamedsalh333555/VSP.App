import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/widgets/booking_type_modal.dart';

class FixtureAuth extends ChangeNotifier implements AuthProvider {
  FixtureAuth(this.player);
  User? player;
  @override
  User? get currentUser => player;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FixtureBooking extends ChangeNotifier implements BookingProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

User user(String id) => User(
  id: id,
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: '2026-12-16T00:00:00Z',
);

void main() {
  for (final changedUser in <User?>[null, user('different-player')]) {
    testWidgets(
      'a stale team lookup cannot open booking UI: ${changedUser?.id}',
      (tester) async {
        final auth = FixtureAuth(user('fixture-player'));
        final booking = FixtureBooking();
        final pending = Completer<Team?>();
        final stadium = Stadium(
          id: 'fixture-stadium',
          name: 'Aswan Fixture Pitch',
          location: 'Aswan',
          imageUrl: '',
          type: 'Football',
          size: '5 vs 5',
          baths: 1,
          cafeteria: 0,
          playersPerTeam: 5,
          totalFieldCapacity: 10,
          area: 'Aswan',
          pricePerHour: 200,
          openingTime: '06:00 PM',
          closingTime: '09:00 PM',
        );
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<BookingProvider>.value(value: booking),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    return TextButton(
                      onPressed: () => BookingEntryFlow.open(
                        context,
                        stadium,
                        BookingType.challenge,
                        lookupTeam: (uid) {
                          expect(uid, 'fixture-player');
                          return pending.future;
                        },
                      ),
                      child: const Text('Challenge fixture'),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Challenge fixture'));
        auth.player = changedUser;
        pending.complete(null);
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('Challenge fixture'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        auth.dispose();
        booking.dispose();
      },
    );
  }
}
