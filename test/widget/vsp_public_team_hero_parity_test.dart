import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/features/player/widgets/team_profile/team_profile_hero_header.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/vsp_team_monogram.dart';

void main() {
  test('crest initials for Arabic, English, and missing names', () {
    expect(VspTeamMonogram.initialsOf('[DEMO] Nile Stars'), 'NS');
    expect(VspTeamMonogram.initialsOf('نجوم أسوان'), 'نأ');
    expect(VspTeamMonogram.initialsOf('  ⚽  '), 'V');
  });

  for (final language in ['ar', 'en']) {
    testWidgets('public team header and shield reveal fit at 320px: $language',
        (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ar = language == 'ar';
      final team = Team(
        id: 'synthetic',
        name: ar ? 'نجوم أسوان' : 'Nile Stars',
        captainName: '',
        captainImageUrl: '',
        date: '',
        stadium: '',
        pricePerPerson: 0,
        currentPlayers: 5,
        maxPlayers: 12,
        governorate: 'Aswan',
        currentShield: 'gold',
        logoUrl: 'null',
      );

      Future<void> pump({TeamShieldTier? tier}) => tester.pumpWidget(MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.35),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TeamProfileHeroHeader(
              team: team,
              currentShield: tier,
              seasonXp: 1600,
              monthlyRank: 2,
              monthlyPoints: 12,
            ),
          ),
        ),
      ));

      const shieldKey = ValueKey('public-season-shield');
      await pump();
      await tester.pumpAndSettle();
      expect(find.byKey(shieldKey), findsNothing);
      expect(find.text(ar ? 'نأ' : 'NS'), findsOneWidget);
      expect(find.text(ar ? 'أسوان · كرة القدم' : 'Aswan · Football'),
          findsOneWidget);
      expect(find.text(ar ? 'المركز 2 هذا الشهر · 12 نقطة'
          : 'Rank 2 this month · 12 pts'), findsOneWidget);

      await pump(tier: TeamShieldTier.gold);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(shieldKey));
      await tester.pumpAndSettle();

      expect(find.text(ar ? 'درع الموسم' : 'Season shield'), findsOneWidget);
      expect(find.text(ar ? '1600 نقطة خبرة' : '1600 XP'), findsOneWidget);
      final dialog = find.byType(AlertDialog);
      final l10n = AppLocalizations.of(tester.element(dialog))!;
      await tester.tap(find.text(l10n.close));
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
