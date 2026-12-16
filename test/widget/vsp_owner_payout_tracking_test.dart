import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/owner_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/owner/screens/owner_ledger_screen.dart';
import 'package:vsp_application/features/owner/widgets/ledger/owner_payout_status.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _Owner extends ChangeNotifier implements AuthProvider {
  @override
  final userModel = UserModel(
    uid: 'fixture-owner',
    email: 'owner@example.invalid',
    role: 'owner',
  );
  @override
  Null get currentUser => null;
  @override
  bool get isInitializing => false;
  @override
  bool get isAuthenticated => true;
  @override
  bool get isOwner => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PayoutFixture extends OwnerRepository {
  final payouts = StreamController<List<Map<String, dynamic>>>.broadcast();

  Future<void> dispose() => payouts.close();
  @override
  Stream<List<Map<String, dynamic>>> getPayoutSettlementsStream() =>
      payouts.stream;
  @override
  Stream<List<Map<String, dynamic>>> getTransactionsStream() =>
      Stream.value(const []);
  @override
  Future<Map<String, dynamic>> getOwnerFinancialSummary(String ownerId) async {
    expect(ownerId, 'fixture-owner');
    return const {'success': true, 'available_balance': 95.75};
  }
}

const _verifiedFixture = {
  'id': 'fixture-payout',
  'status': 'approved',
  'amount': '95.75',
  'destination': '01012345678',
  'created_at': '2026-12-14T12:00:00Z',
  'reference_number': 'FIXTURE-REF',
};

void main() {
  setUpAll(loadJourneyFonts);
  test('only a transferred request exposes its known reference', () {
    final pending = OwnerPayoutStatus.fromRow(_verifiedFixture)!;
    expect(pending.isOpen, isTrue);
    expect(pending.reference, isNull);
    expect(pending.maskedDestination, '•••• 5678');
    expect(pending.amountLabel(false), '95.75 EGP');
    final completed = OwnerPayoutStatus.fromRow({
      ..._verifiedFixture,
      'status': 'completed',
    })!;
    expect(completed.isOpen, isFalse);
    expect(completed.reference, 'FIXTURE-REF');
    expect(
      OwnerPayoutStatus.fromRow({
        ..._verifiedFixture,
        'destination': '1234',
      })?.maskedDestination,
      '••••',
    );
  });

  for (final ar in [false, true]) {
    testWidgets(
      'tracks open request, masks destination, and fails closed on errors: ar=$ar',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 568);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final owner = _Owner();
        final fixture = _PayoutFixture();
        addTearDown(owner.dispose);
        addTearDown(fixture.dispose);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: owner),
              Provider<OwnerRepository>.value(value: fixture),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              locale: Locale(ar ? 'ar' : 'en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const OwnerLedgerScreen(),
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
        final withdraw = find.text(
          ar ? 'طلب تسوية وسحب الرصيد' : 'Request Payout Settlement',
        );
        final track = find.text(ar ? 'تابع طلبك' : 'Track your request');
        expect(
          withdraw,
          findsNothing,
          reason: 'Status is not known before the first read',
        );
        fixture.payouts.add([_verifiedFixture]);
        await tester.pumpAndSettle();
        expect(withdraw, findsNothing);
        await tester.ensureVisible(track);
        await tester.pumpAndSettle();
        await tester.tap(track);
        await tester.pumpAndSettle();
        expect(
          find.text(
            ar ? 'اتوافق عليه ولسه ما اتحوّلش' : 'Approved, not transferred',
          ),
          findsOneWidget,
        );
        expect(find.text('•••• 5678'), findsOneWidget);
        expect(find.text('01012345678'), findsNothing);
        expect(find.text('FIXTURE-REF'), findsNothing);
        await tester.tap(find.text(ar ? 'إغلاق' : 'Close'));
        await tester.pumpAndSettle();
        fixture.payouts.addError(StateError('fixture read failure'));
        await tester.pumpAndSettle();
        expect(withdraw, findsNothing);
        expect(track, findsNothing);
        fixture.payouts.add([
          {..._verifiedFixture, 'status': 'completed'},
        ]);
        await tester.pumpAndSettle();
        expect(withdraw, findsOneWidget);
        expect(track, findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
