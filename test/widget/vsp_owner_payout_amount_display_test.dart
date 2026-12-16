import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/repositories/owner_repository.dart';
import 'package:vsp_application/features/owner/screens/owner_ledger_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _FixtureOwner extends ChangeNotifier implements AuthProvider {
  @override
  final userModel = UserModel(
    uid: 'fixture-owner',
    email: 'owner@example.invalid',
    role: 'owner',
    p2pInstapay: 'fixture-only',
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

class _FixtureLedger extends OwnerRepository {
  _FixtureLedger(this.balance);
  final double balance;

  @override
  Stream<List<Map<String, dynamic>>> getTransactionsStream() => Stream.value([
    {
      'id': 'fixture-entry',
      'type': 'payment',
      'amount': 100.00,
      'payment_method': 'card',
      'created_at': '2026-12-14T12:00:00Z',
    },
  ]);

  @override
  Stream<List<Map<String, dynamic>>> getPayoutSettlementsStream() => Stream.value(const []);

  @override
  Future<Map<String, dynamic>> getOwnerFinancialSummary(String ownerId) async {
    expect(ownerId, 'fixture-owner');
    return {'success': true, 'available_balance': balance};
  }
}

void main() {
  setUpAll(loadJourneyFonts);

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final balance in [95.75, 95.25]) {
      testWidgets('Payout dialog matches available cents ($locale, $balance)', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final captureKey = GlobalKey();
        final owner = _FixtureOwner();
        addTearDown(owner.dispose);
        final ar = locale.languageCode == 'ar';
        final amount = balance.toStringAsFixed(2);
        final currency = ar ? 'ج.م' : 'EGP';

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: owner),
              Provider<OwnerRepository>(create: (_) => _FixtureLedger(balance)),
            ],
            child: MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: RepaintBoundary(key: captureKey, child: child!),
              ),
              home: const OwnerLedgerScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('$amount $currency'), findsOneWidget);
        if (balance == 95.75) {
          await captureJourney(tester, captureKey, 'owner-ledger-$locale');
        }
        await tester.tap(
          find.text(ar ? 'طلب تسوية وسحب الرصيد' : 'Request Payout Settlement'),
        );
        await tester.pumpAndSettle();
        final field = find.byType(TextField);
        final controller = tester.widget<TextField>(field).controller!;
        expect(controller.text, amount);
        if (balance == 95.75) {
          await captureJourney(tester, captureKey, 'payout-dialog-$locale');
        }
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('$amount $currency'),
          ),
          findsOneWidget,
        );
        final shortcut = find.text(
          ar
              ? 'سحب كامل الرصيد ($amount $currency)'
              : 'Withdraw Full Balance ($amount $currency)',
        );
        await tester.enterText(field, '96');
        await tester.pumpAndSettle();
        final confirm = find.widgetWithText(
          ElevatedButton,
          ar ? 'تأكيد الإرسال' : 'Confirm Request',
        );
        expect(tester.widget<ElevatedButton>(confirm).onPressed, isNull);
        await tester.enterText(field, ar ? '٩٥٫٢٥' : '95.25');
        await tester.pumpAndSettle();
        expect(controller.text, '95.25');
        expect(tester.widget<ElevatedButton>(confirm).onPressed, isNotNull);
        await tester.enterText(field, '95.259');
        await tester.pumpAndSettle();
        expect(controller.text, '95.25');
        await tester.ensureVisible(shortcut);
        await tester.tap(shortcut);
        await tester.pumpAndSettle();
        expect(controller.text, amount);
        expect(tester.widget<ElevatedButton>(confirm).onPressed, isNotNull);
        await tester.tap(find.text(ar ? 'إلغاء' : 'Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
