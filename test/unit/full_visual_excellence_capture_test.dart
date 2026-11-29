import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_tokens.dart';
import 'package:vsp_application/features/player/widgets/booking/booking_bottom_bar.dart';
import 'package:vsp_application/features/player/widgets/payment/payment_countdown_header.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/owner_operational_finance_card.dart';
import 'package:vsp_application/features/owner/widgets/ledger/owner_ledger_balance_cards.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  setUpAll(() async {
    if (Platform.environment['VSP_CAPTURE_UI'] == '1') {
      final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
      for (final entry in manifest) {
        final map = entry as Map<String, dynamic>;
        final family = map['family'] as String;
        if (family != 'MaterialIcons' && !family.toLowerCase().contains('iconsax')) continue;
        final loader = FontLoader(family);
        for (final font in map['fonts'] as List<dynamic>) {
          final asset = (font as Map<String, dynamic>)['asset'] as String;
          loader.addFont(rootBundle.load(asset));
        }
        await loader.load();
      }
    }
    for (final family in ['Tajawal', 'Poppins']) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        final bytes = File('assets/fonts/$family-$weight.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  });

  for (final language in ['ar', 'en']) {
    for (final width in [320.0, 390.0]) {
      testWidgets('capture checkout and owner components $language $width', (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final isAr = language == 'ar';
        final widgets = <String, Widget>{
          'booking-footer': BookingBottomBar(
            isOpenJoin: false, isPrivate: true,
            onPrivateChanged: (_) {}, initialPlayersCount: 1,
            maxPlayersCount: 10, onPlayersCountChanged: (_) {},
            hasBallOption: false, isBallRented: false,
            onBallRentedChanged: (_) {}, ballPrice: 0, totalPrice: 300,
            depositAmount: 0, needsDeposit: false, isSlotSelected: true,
            isLoading: false, onConfirmPressed: () {},
          ),
          'checkout-header': PaymentCountdownHeader(
            remainingSeconds: 125, amountToPay: 300,
            totalAmountWithFees: 325.82, isChampionship: false,
            hasDeposit: false, currency: 'EGP', isArabic: isAr,
          ),
          'owner-finance': OwnerOperationalFinanceCard(
            collectedOnline: 1200, onlinePending: 300, onlineHeld: 150,
            availableBalance: 950, upcomingValue: 300, isProOwner: true,
            onOpenLedger: () {}, onRequestPayout: () {}, isArabic: isAr,
          ),
          'owner-balance': OwnerDigitalBalanceCard(
            digitalBalance: 950, isAr: isAr, onRequestPayout: () {},
            completedBookingsCount: 8, totalWithdrawn: 500,
            upcomingOnlineRevenue: 300, vspFundedAwardsAmount: 120,
          ),
        };
        for (final entry in widgets.entries) {
          final key = GlobalKey();
          await tester.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData.dark().copyWith(
              scaffoldBackgroundColor: VSPColors.background,
              textTheme: ThemeData.dark().textTheme.apply(
                fontFamily: isAr ? 'Tajawal' : 'Poppins',
              ),
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: RepaintBoundary(key: key, child: entry.value),
              ),
            ),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: entry.key);
          if (Platform.environment['VSP_CAPTURE_UI'] == '1') {
            final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 2);
              final data = await image.toByteData(format: ui.ImageByteFormat.png);
              image.dispose();
              if (data == null) throw StateError('PNG encoding failed');
              final file = File('visual-evidence/components/${entry.key}-$language-${width.toInt()}.png');
              await file.parent.create(recursive: true);
              await file.writeAsBytes(data.buffer.asUint8List());
            });
          }
        }
      });
    }
  }
}
