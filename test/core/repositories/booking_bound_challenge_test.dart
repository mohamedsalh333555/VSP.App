import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/repositories/booking/booking_creation_coordinator.dart';
import 'package:vsp_application/data/models.dart';

BookingDraft draft({String? challengeCode = ' VSP-TEST ', String? opponent = 'opponent-team'}) {
  return BookingDraft(
    stadiumId: 'pitch-fixture', stadiumName: 'Fixture', ownerId: 'owner-fixture',
    startTime: DateTime.utc(2027, 3, 2, 10), endTime: DateTime.utc(2027, 3, 2, 11),
    bookingType: BookingType.challenge, challengeCode: challengeCode,
    playerTeamId: 'captain-team', opponentTeamId: opponent, idempotencyKey: 'fixture-attempt',
    isPrivate: true, rentBall: false, totalPrice: 100, paymentMethod: 'paymob',
  );
}

Matcher state(String code) => isA<StateError>().having((e) => e.message, 'booking code', code);

void main() {
  test('forwards both selected teams and never fetches a mismatched booking', () async {
    var calls = 0;
    final client = SupabaseClient(
      'https://fixture.invalid', 'not-a-real-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        calls++;
        expect(request.url.host, 'fixture.invalid');
        expect(request.url.path, '/rest/v1/rpc/create_bound_challenge_booking_atomic');
        final params = jsonDecode(request.body) as Map;
        expect(params['p_challenge_code'], 'VSP-TEST');
        expect(params['p_expected_player_team'], 'captain-team');
        expect(params['p_expected_opponent_team'], 'opponent-team');
        expect(params['p_idempotency_key'], 'fixture-attempt');
        return http.Response('{"success":false,"error":"CHALLENGE_SELECTION_CHANGED"}',
            200, headers: {'content-type': 'application/json'}, request: request);
      }),
    );
    addTearDown(client.dispose);
    final coordinator = BookingCreationCoordinator(client: client);
    await expectLater(coordinator.createBooking(draft: draft(), userId: 'fixture-auth',
        getBookingById: (_) async => throw StateError('unexpected booking fetch')),
        throwsA(state('CHALLENGE_SELECTION_CHANGED')));
    expect(calls, 1);
  });

  test('incomplete or same-team challenge never falls back to another booking kind', () async {
    final client = SupabaseClient(
      'https://fixture.invalid', 'not-a-real-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((_) async => throw StateError('unexpected network')),
    );
    addTearDown(client.dispose);
    final coordinator = BookingCreationCoordinator(client: client);
    for (final item in [draft(challengeCode: null), draft(opponent: null), draft(opponent: 'captain-team')]) {
      await expectLater(coordinator.createBooking(draft: item, userId: 'fixture-auth',
          getBookingById: (_) async => null), throwsA(state('CHALLENGE_SELECTION_CHANGED')));
    }
  });

  test('missing server contract fails closed instead of using the legacy writer', () async {
    var calls = 0;
    final client = SupabaseClient(
      'https://fixture.invalid', 'not-a-real-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        calls++;
        expect(request.url.path, '/rest/v1/rpc/create_bound_challenge_booking_atomic');
        return http.Response('{"code":"PGRST202","message":"missing function"}',
            404, headers: {'content-type': 'application/json'}, request: request);
      }),
    );
    addTearDown(client.dispose);
    final coordinator = BookingCreationCoordinator(client: client);
    await expectLater(coordinator.createBooking(draft: draft(), userId: 'fixture-auth',
        getBookingById: (_) async => null), throwsA(state('CHALLENGE_SELECTION_UNAVAILABLE')));
    expect(calls, 1);
  });
}
