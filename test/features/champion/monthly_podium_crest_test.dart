import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/champion/champion_podium_components.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/shared/widgets/shields/vsp_shield_badge.dart';
import 'package:vsp_application/shared/widgets/vsp_team_monogram.dart';

void main() {
  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets('monthly podium shares team crest and fallback in ${locale.languageCode}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final rank in [2, 1, 3])
                  Expanded(
                    child: ChampionPodiumItem(
                      key: ValueKey('podium-$rank'),
                      rank: rank,
                      name: 'Team $rank',
                      logo: '',
                      points: rank * 10,
                      pointsLabel: 'pts',
                      currentShield: TeamShieldTier.gold,
                      badgeIcon: Icons.star,
                      borderColor: Colors.white,
                      bgColor: Colors.black,
                      isCenter: rank == 1,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ChampionPodiumItem), findsNWidgets(3));
      expect(find.byType(ChampionPodiumCrest), findsNWidgets(3));
      final first = find.byKey(const ValueKey('podium-1'));
      final leftOrRight = find.byKey(const ValueKey('podium-2'));
      final opposite = find.byKey(const ValueKey('podium-3'));
      final xr = tester.getCenter(leftOrRight).dx;
      final xl = tester.getCenter(opposite).dx;
      expect(tester.getCenter(first).dx, closeTo((xl + xr) / 2, 1));
      for (final rank in [1, 2, 3]) {
        final card = find.byKey(ValueKey('podium-$rank'));
        final crest = find.descendant(
          of: card,
          matching: find.byType(ChampionPodiumCrest),
        );
        expect(find.text('Team $rank'), findsOneWidget);
        expect(find.text('${rank * 10} pts'), findsOneWidget);
        expect(find.descendant(of: card, matching: find.byType(ClipOval)),
            findsNothing);
        expect(find.descendant(of: crest, matching: find.byType(VspTeamMonogram)),
            findsOneWidget);
        final shield = find.descendant(of: card, matching: find.byType(VspShieldBadge));
        expect(shield, findsOneWidget);
        expect(tester.getCenter(shield).dy, greaterThan(tester.getCenter(crest).dy));
        expect(tester.getCenter(find.text('${rank * 10} pts')).dy,
            greaterThan(tester.getCenter(shield).dy));
        expect(tester.getSize(crest).width, greaterThanOrEqualTo(46));
      }
      final visibleCrest = tester.widget<ChampionPodiumCrest>(
        find.descendant(of: first, matching: find.byType(ChampionPodiumCrest)),
      );
      final directLogo = ChampionPodiumCrest(
        logo: 'https://example.invalid/team-logo.png',
        initials: visibleCrest.initials,
        size: visibleCrest.size,
        color: visibleCrest.color,
      ).build(tester.element(first)) as VspTeamMonogram;
      final sized = directLogo.build(tester.element(first)) as SizedBox;
      final image = sized.child! as CachedNetworkImage;
      expect(image.fit, BoxFit.contain);
      expect(image.imageUrl, 'https://example.invalid/team-logo.png');
      final sameFallback = const VspTeamMonogram(
        teamName: '[DEMO] Aswan Stars',
        logoUrl: 'invalid-logo',
      ).build(tester.element(first)) as SizedBox;
      expect(((sameFallback.child! as Container).child! as Text).data, 'AS');
      expect(tester.takeException(), isNull);
    });
  }
}
