import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import 'package:vsp_application/core/providers/stadium_provider.dart';
import 'package:vsp_application/core/repositories/booking/booking_creation_coordinator.dart';
import 'package:vsp_application/core/repositories/stadium_repository.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/services/payment_checkout_service.dart';

class _ReturnedBooking extends Fake implements Booking {
  @override
  String get id => 'fixture';
}

class _Pages extends StadiumRepository {
  final requests = <Completer<Map<String, dynamic>>>[];
  final offsets = <int>[];

  @override
  Future<Map<String, dynamic>> getStadiumsPaginated({
    int limit = 10,
    dynamic startAfter,
    String? governorate,
    String? sportType,
    String? pitchSize,
    List<String>? sportTypes,
    List<String>? pitchSizes,
    double? minPrice,
    double? maxPrice,
    bool? noDepositOnly,
  }) async {
    offsets.add(startAfter as int? ?? 0);
    final next = Completer<Map<String, dynamic>>();
    requests.add(next);
    return next.future;
  }

  void respond(int index, int start, int count) {
    requests[index].complete({
      'items': List.generate(count, (i) => Stadium.fromMap({'id': 'venue-${start + i}'})),
      'lastDoc': offsets[index] + count,
    });
  }
}

void main() {
  test('overlapping filtered pages stay distinct, stop after last page', () async {
    final repo = _Pages();
    final model = StadiumProvider(repository: repo);
    addTearDown(model.dispose);
    final first = model.fetchStadiumsWithParams(isRefresh: true);
    repo.respond(0, 0, 10);
    await first;
    final second = model.fetchStadiumsWithParams();
    await model.fetchStadiumsWithParams();
    repo.respond(1, 9, 3);
    await second;
    expect(model.allStadiums, hasLength(12));
    expect(model.filteredStadiums, hasLength(12));
    expect(model.filteredStadiums.last.id, 'venue-11');
    expect(model.hasMore, isFalse);
    await model.fetchStadiumsWithParams();
    expect(repo.offsets, [0, 10]);
  });

  test('late results from the previous filter are ignored', () async {
    final repo = _Pages();
    final model = StadiumProvider(repository: repo);
    addTearDown(model.dispose);
    final old = model.fetchStadiumsWithParams(isRefresh: true, governorate: 'Aswan');
    final latest = model.fetchStadiumsWithParams(isRefresh: true, governorate: 'Luxor');
    repo.respond(1, 20, 1);
    await latest;
    repo.respond(0, 0, 10);
    await old;
    expect(model.filteredStadiums.single.id, 'venue-20');
    expect(model.isLoading, isFalse);
    expect(model.isLoadingMore, isFalse);
  });

  for (final challenge in [false, true]) {
    test('same draft sends same request key, challenge=$challenge', () async {
      final keys = <String>[];
      final routes = <String>[];
      final client = SupabaseClient(
        'https://fixture.invalid', 'fixture',
        httpClient: MockClient((request) async {
          routes.add(request.url.pathSegments.last);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          keys.add(body['p_idempotency_key'] as String);
          return http.Response(
            jsonEncode({'success': true, 'booking_id': 'fixture', 'idempotent': true}),
            200, request: request, headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(() async { await client.dispose(); });
      final service = BookingCreationCoordinator(client: client);
      final draft = BookingDraft(
        stadiumId: 'stadium', stadiumName: 'Pitch', ownerId: 'owner',
        startTime: DateTime.utc(2027, 1, 1, 10), endTime: DateTime.utc(2027, 1, 1, 11),
        bookingType: challenge ? BookingType.challenge : BookingType.personal,
        challengeCode: challenge ? 'example' : null,
        isPrivate: true, rentBall: false, totalPrice: 100, idempotencyKey: 'first',
      );
      for (final item in [draft, draft.copyWith(), draft.copyWith(idempotencyKey: 'second')]) {
        final result = await service.createBooking(
          draft: PaymentCheckoutService.preparePendingDraft(item),
          userId: 'player',
          getBookingById: (_) async => _ReturnedBooking(),
        );
        expect(result.id, 'fixture');
      }
      expect(keys, ['first', 'first', 'second']);
      expect(routes, everyElement(challenge ? 'create_challenge_booking_atomic' : 'create_booking_atomic'));
    });
  }
}
