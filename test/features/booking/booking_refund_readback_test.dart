import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/repositories/booking/booking_cancellation_coordinator.dart';
import 'package:vsp_application/core/repositories/booking/booking_query_coordinator.dart';
import 'package:vsp_application/core/repositories/booking_repository.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/widgets/bookings/owner_schedule_slots_builder.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/player_booking_cancel_dialog.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/player_booking_card.dart';
import 'package:vsp_application/features/player/widgets/user_bookings/refund_badge_widget.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/primary_button.dart';

const bookingId = '00000000-0000-4000-8000-000000000001';
const playerId = '00000000-0000-4000-8000-000000000002';
const ownerId = '00000000-0000-4000-8000-000000000003';
const stadiumId = '00000000-0000-4000-8000-000000000004';

/// A single row behind fake PostgREST responses, never a remote Supabase project.
/// Real query/cancellation coordinators and mapper still parse the wire data.
class BookingWireFixture implements BookingRepository {
  final day = DateTime.now().add(const Duration(days: 7));
  bool allowReadback = true;
  int cancelCalls = 0;
  int manualCalls = 0;
  late final Map<String, dynamic> row;
  late final SupabaseClient db;
  late final BookingQueryCoordinator query;

  BookingWireFixture() {
    row = {
      'id': bookingId,
      'user_id': playerId,
      'created_by_user_id': playerId,
      'owner_id': ownerId,
      'stadium_id': stadiumId,
      'stadium_name': 'Fixture Pitch',
      'start_time': _atHour(19),
      'end_time': _atHour(20),
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'booking_type': 'personal',
      'status': 'confirmed',
      'is_paid': true,
      'total_price': 120,
      'payment_method': 'card',
      'payment_status': 'paid',
      'payment_transaction_id': 'CHARGE_NOT_A_REFUND',
    };
    db = SupabaseClient(
      'https://booking-wire.invalid',
      'fixture-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path == '/rest/v1/bookings') {
          final byId = request.url.queryParameters['id'] == 'eq.$bookingId';
          if (byId && !allowReadback) {
            return http.Response(
              '{"message":"synthetic unavailable"}',
              403,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }
          if (byId) {
            // maybeSingle uses an array response.
            return _ok(request, [row]);
          }
          final isOwner =
              request.url.queryParameters['owner_id'] == 'eq.$ownerId';
          final isPlayer =
              request.url.queryParameters['or']?.contains(playerId) == true;
          assert(isOwner || isPlayer);
          return _ok(request, [row]);
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith(
              '/rpc/owner_cancel_manual_booking_atomic',
            )) {
          manualCalls++;
          return _ok(request, {
            'success': false,
            'message': 'Synthetic manual rejection',
          });
        }
        fail(
          'Unexpected fixture request: ${request.method} ${request.url.path}',
        );
      }),
    );
    query = BookingQueryCoordinator(client: db);
  }

  String _atHour(int hour) =>
      DateTime(day.year, day.month, day.day, hour).toUtc().toIso8601String();
  static http.Response _ok(http.Request request, Object body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json'},
    request: request,
  );
  Booking get current => Booking.fromFirestore(row, bookingId);

  @override
  Future<List<Booking>> getUserBookingsDirectly(String userId) =>
      query.getUserBookingsDirectly(userId);
  @override
  Stream<List<Booking>> getUserBookings(String userId) => const Stream.empty();
  @override
  Future<Booking?> getBookingById(String id) => query.getBookingById(id);

  @override
  Future<bool> cancelBooking(String id) async {
    // Synthetic provider acknowledgement, not a Paymob/Functions integration.
    if (id != bookingId) throw StateError('Unexpected booking ID');
    cancelCalls++;
    row['status'] = 'cancelled';
    row['payment_reconcile_state'] = 'refund_pending';
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget shell(Widget body, {String language = 'en'}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: Locale(language),
  home: Scaffold(body: body),
);

void main() {
  testWidgets(
    'Player cancel keeps shared ID in history while owner slot reopens',
    (tester) async {
      final api = BookingWireFixture();
      final provider = BookingProvider(repository: api);
      provider.loadUserBookings(playerId);
      await tester.pump();
      expect(provider.upcomingBookings.single.id, bookingId);
      final beforeOwner = (await api.query.fetchOwnerBookingsDirectly(
        ownerId,
      )).single;
      expect(beforeOwner.id, provider.upcomingBookings.single.id);

      final venue = Stadium(
        id: stadiumId,
        name: 'Fixture Pitch',
        location: 'Aswan',
        imageUrl: '',
        type: 'Football',
        size: '5v5',
        baths: 0,
        cafeteria: 0,
        playersPerTeam: 5,
        totalFieldCapacity: 10,
        pricePerHour: 120,
        area: 'Aswan',
        openingTime: '18:00',
        closingTime: '23:00',
      );
      late BuildContext screenContext;
      await tester.pumpWidget(
        ChangeNotifierProvider<BookingProvider>.value(
          value: provider,
          child: shell(
            Builder(
              builder: (ctx) {
                screenContext = ctx;
                final state = ctx.watch<BookingProvider>();
                return ListView(
                  children: [
                    if (state.upcomingBookings.isNotEmpty)
                      ElevatedButton(
                        onPressed: () => PlayerBookingCancelDialog.show(
                          ctx,
                          state.upcomingBookings.single,
                        ),
                        child: const Text('Cancel fixture booking'),
                      ),
                    for (final row in state.historyBookings)
                      PlayerBookingCard(booking: row, isHistory: true),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Map<String, dynamic> ownerSlot(Booking b) =>
          OwnerScheduleSlotsBuilder.generateRawSlots(
            selectedStadium: venue,
            selectedDate: DateTime(api.day.year, api.day.month, api.day.day),
            dayBookings: [if (b.status != BookingStatus.cancelled) b],
            context: screenContext,
          ).singleWhere((s) => s['hour'] == 19 && s['minute'] == 0);

      expect((ownerSlot(beforeOwner)['booking'] as Booking).id, bookingId);
      await tester.tap(find.text('Cancel fixture booking'));
      await tester.pumpAndSettle();
      expect(find.textContaining('120 EGP'), findsNothing);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Cancel'));
      await tester.pump();
      // The refund-pending badge has an indeterminate progress animation.
      await tester.pump(const Duration(milliseconds: 400));
      expect(api.cancelCalls, 1);
      expect(provider.upcomingBookings, isEmpty);
      expect(provider.historyBookings.single.id, bookingId);
      expect(
        provider.historyBookings.single.effectivePaymentState,
        'refund_pending',
      );
      expect(find.text('Bank refund processing...'), findsOneWidget);
      expect(find.byType(RefundBadgeWidget), findsNothing);

      final afterOwner = (await api.query.fetchOwnerBookingsDirectly(
        ownerId,
      )).single;
      expect(afterOwner.id, provider.historyBookings.single.id);
      expect(afterOwner.effectivePaymentState, 'refund_pending');
      expect(ownerSlot(afterOwner)['booking'], isNull);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Booking cancelled successfully'), findsOneWidget);
      expect(find.textContaining('3–5 business days'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      provider.dispose();
    },
  );

  testWidgets('Unavailable readback never deletes the last known booking', (
    tester,
  ) async {
    final api = BookingWireFixture()..allowReadback = false;
    final provider = BookingProvider(repository: api);
    provider.loadUserBookings(playerId);
    await tester.pump();
    expect(provider.userBookings.single.id, bookingId);
    expect(await provider.cancelBooking(bookingId), isTrue);
    expect(provider.userBookings.single.id, bookingId);
    expect(provider.historyBookings, isEmpty, reason: 'No server row read yet');
    provider.dispose();
  });

  testWidgets(
    'Recorded refund without an amount never uses the booking price',
    (tester) async {
      final api = BookingWireFixture();
      api.row.addAll({
        'status': 'cancelled',
        'payment_reconcile_state': 'refunded',
        'refund_transaction_id': 'REFUND_123',
      });
      var booking = (await api.query.getUserBookingsDirectly(playerId)).single;
      await tester.pumpWidget(
        shell(PlayerBookingCard(booking: booking, isHistory: true)),
      );
      expect(
        tester
            .widget<RefundBadgeWidget>(find.byType(RefundBadgeWidget))
            .refundInfo
            .refundAmount,
        isNull,
      );
      expect(find.text('Ref: #REFUND_123'), findsOneWidget);

      api.row.remove('refund_transaction_id');
      api.row['refund_amount'] = '105.25';
      booking = (await api.query.getUserBookingsDirectly(playerId)).single;
      await tester.pumpWidget(
        shell(PlayerBookingCard(booking: booking, isHistory: true)),
      );
      final refund = tester
          .widget<RefundBadgeWidget>(find.byType(RefundBadgeWidget))
          .refundInfo;
      expect(refund.refundAmount, 105.25);
      expect(refund.refundTransactionId, isNull);
      expect(find.textContaining('CHARGE_NOT_A_REFUND'), findsNothing);
    },
  );

  test(
    'Manual cancellation returning success:false does not report success',
    () async {
      final api = BookingWireFixture();
      api.row['payment_transaction_id'] = 'MANUAL_FIXTURE';
      await expectLater(
        BookingCancellationCoordinator(
          client: api.db,
        ).cancelBooking(booking: api.current, bookingId: bookingId),
        throwsException,
      );
      expect(api.manualCalls, 1);
    },
  );
}
