import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/booking_provider.dart';
import 'package:vsp_application/core/repositories/owner_repository.dart';
import 'package:vsp_application/core/utils/vsp_quick_booking_receipt_formatter.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/widgets/bookings/owner_schedule_slots_builder.dart';
import 'package:vsp_application/features/owner/widgets/quick_phone_booking_modal.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

final stadium = Stadium(
  id: 'fixture-pitch',
  ownerId: 'fixture-owner',
  name: 'Aswan night fixture',
  imageUrl: '',
  location: 'Aswan',
  governorate: 'Aswan',
  isVerified: true,
  type: 'Football',
  size: '5 vs 5',
  baths: 1,
  cafeteria: 0,
  playersPerTeam: 5,
  totalFieldCapacity: 10,
  area: 'Aswan',
  pricePerHour: 120,
  openingTime: '20:00',
  closingTime: '03:15',
);
final shift = DateTime(2027, 6, 1);
final afterMidnight = DateTime(2027, 6, 2, 0, 30);

class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  bool get isOwner => true;
  @override
  final currentUser = const User(
    id: 'fixture-owner',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2027-01-01',
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BookingProvider extends ChangeNotifier implements BookingProvider {
  int refreshes = 0;
  @override
  Future<void> loadOwnerBookings(
    String ownerId, {
    List<String>? stadiumIds,
    bool forceRefresh = false,
  }) async {
    expect(ownerId, 'fixture-owner');
    if (forceRefresh) refreshes++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OwnerRepo extends Fake implements OwnerRepository {
  final bool conflict;
  _OwnerRepo({required this.conflict});
  int calls = 0;
  @override
  Future<Map<String, dynamic>> createManualBookingAtomic({
    required String ownerId,
    required String stadiumId,
    required DateTime startTime,
    required DateTime endTime,
    required String customerName,
    String? customerPhone,
    String? notes,
    required double totalPrice,
    required double collectedAmount,
    required int playerCount,
  }) async {
    calls++;
    expect(ownerId, 'fixture-owner');
    expect(stadiumId, stadium.id);
    expect(startTime, afterMidnight);
    expect(endTime, afterMidnight.add(const Duration(hours: 1)));
    expect(customerName, 'Fixture Captain');
    expect(customerPhone, '01000000000');
    return conflict
        ? {'success': false, 'code': 'SLOT_LOCKED_OR_TAKEN'}
        : {
            'success': true,
            'booking_id': 'confirmed-fixture',
            'total_price': 120,
            'collected_amount': 0,
          };
  }
}

Booking _bookAt(DateTime start, DateTime end) => Booking(
  id: 'fixture-reservation',
  stadiumId: stadium.id,
  stadiumName: stadium.name,
  ownerId: 'fixture-owner',
  createdByUserId: 'fixture-player',
  startTime: start,
  endTime: end,
  bookingType: BookingType.personal,
  isPrivate: true,
  rentBall: false,
  totalPrice: 120,
  paymentMethod: 'cash',
  status: BookingStatus.confirmed,
  createdAt: DateTime(2027, 6),
);

void main() {
  setUpAll(initializeDateFormatting);
  testWidgets(
    'overnight grid uses absolute time overlap and actual calendar day',
    (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      );
      final slots = OwnerScheduleSlotsBuilder.generateRawSlots(
        selectedStadium: stadium,
        selectedDate: shift,
        dayBookings: [
          _bookAt(DateTime(2027, 6, 1, 23, 50), DateTime(2027, 6, 2, 0, 20)),
          _bookAt(DateTime(2027, 6, 3, 0, 30), DateTime(2027, 6, 3, 1)),
        ],
        context: context,
      );
      final actual = slots.singleWhere((s) => s['slotTime'] == afterMidnight);
      final previous = slots.singleWhere(
        (s) => s['slotTime'] == DateTime(2027, 6, 2),
      );
      expect(previous['type'], 'player');
      expect(actual['type'], 'empty');
      expect(actual['nightLabel'], contains('2 Jun'));
      expect(slots.last['slotEndTime'], DateTime(2027, 6, 2, 3, 15));
    },
  );

  test(
    'manual cash receipt never calls an after-midnight hand collection electronic',
    () {
      final result = VSPQuickBookingReceiptFormatter.buildReceiptMessage(
        stadiumName: stadium.name,
        bookingRef: 'fixture-ref',
        customerName: 'fixture',
        startTime: DateTime(2027, 6, 1, 23, 30),
        endTime: afterMidnight,
        totalPrice: 120.5,
        depositPaid: 120.5,
        isArabic: false,
        isManualCash: true,
      );
      expect(result, contains('1 Jun 2027'));
      expect(result, contains('2 Jun 2027'));
      expect(result, contains('Cash collected: 120.50 EGP'));
      expect(result, isNot(contains('online')));
    },
  );

  for (final conflict in [false, true]) {
    testWidgets(
      'manual booking uses actual date before receipt (conflict=$conflict)',
      (tester) async {
        final auth = _Auth();
        final bookings = _BookingProvider();
        final repo = _OwnerRepo(conflict: conflict);
        QuickPhoneBookingDraft? saved;
        addTearDown(auth.dispose);
        addTearDown(bookings.dispose);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<BookingProvider>.value(value: bookings),
              Provider<OwnerRepository>.value(value: repo),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => QuickPhoneBookingModal.show(
                      context,
                      stadium: stadium,
                      date: shift,
                      slotTime: '00:30',
                      startTime: afterMidnight,
                      endTime: afterMidnight.add(const Duration(hours: 1)),
                      defaultPrice: 120,
                      maxAvailableMinutes: 90,
                      initialDraft: const QuickPhoneBookingDraft(
                        'previous-owner',
                        'Previous owner private draft',
                        '01000000001',
                        '20',
                        60,
                      ),
                      onChooseAnotherSlot: (draft) => saved = draft,
                    ),
                    child: const Text('Open fixture booking'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open fixture booking'));
        await tester.pumpAndSettle();
        expect(find.textContaining('2 Jun 2027'), findsOneWidget);
        expect(
          find.textContaining('Shift: Tuesday, 1 Jun 2027'),
          findsOneWidget,
        );
        expect(find.text('Previous owner private draft'), findsNothing);
        final fields = find.byType(TextField);
        await tester.ensureVisible(fields.at(0));
        await tester.enterText(fields.at(0), 'Fixture Captain');
        await tester.ensureVisible(fields.at(1));
        await tester.enterText(fields.at(1), '01000000000');
        tester.testTextInput.hide();
        final submit = find.text('Confirm Instant Booking');
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(repo.calls, 1);
        final share = find.text('Send WhatsApp Receipt');
        if (conflict) {
          expect(share, findsNothing);
          expect(bookings.refreshes, 1);
          final back = find.text('Back to schedule');
          await tester.ensureVisible(back);
          await tester.tap(back);
          await tester.pumpAndSettle();
          expect(saved?.customer, 'Fixture Captain');
          expect(saved?.phone, '01000000000');
        } else {
          expect(share, findsOneWidget);
          await tester.tap(find.text('Done / Close'));
          await tester.pumpAndSettle();
        }
      },
    );
  }
}
