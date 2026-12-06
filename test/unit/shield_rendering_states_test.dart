import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/shared/widgets/shields/vsp_shield_badge.dart';

void main() {
  test(
    'display state follows authoritative current tier, not locally calculated XP',
    () {
      for (final current in TeamShieldTier.values) {
        for (final tier in TeamShieldTier.values.where(
          (t) => t != TeamShieldTier.none,
        )) {
          final expected = tier == current
              ? VspShieldState.current
              : tier.index < current.index
              ? VspShieldState.earned
              : tier == current.nextTier
              ? VspShieldState.next
              : VspShieldState.locked;
          expect(shieldStateForTier(tier, current), expected);
        }
      }
    },
  );

  for (final ar in [true, false]) {
    testWidgets(
      'all tiers retain the same original image at every size and state: $ar',
      (tester) async {
        for (final tier in TeamShieldTier.values) {
          final original =
              tier.assetPath ?? VSPDSGamificationAssets.badgeLocked;
          final bounds = VspShieldBadge.artworkBounds(tier);
          for (final size in [24.0, 40.0, 56.0, 112.0, 160.0]) {
            for (final state in VspShieldState.values) {
              await tester.pumpWidget(
                MaterialApp(
                  home: Scaffold(
                    body: Directionality(
                      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
                      child: Center(
                        child: VspShieldBadge(
                          tier: tier,
                          size: size,
                          displayState: state,
                          showStateMarker: true,
                          isArabic: ar,
                        ),
                      ),
                    ),
                  ),
                ),
              );
              final image = tester.widget<Image>(find.byType(Image));
              expect((image.image as AssetImage).assetName, original);
              expect(image.fit, BoxFit.contain);
              expect(image.width, image.height);
              expect(
                tester.getSize(find.byType(VspShieldBadge)),
                Size.square(size),
              );
              expect(
                image.width! /
                    512 *
                    (bounds.width > bounds.height
                        ? bounds.width
                        : bounds.height),
                closeTo(size * .90, .001),
              );
              final locked =
                  tier != TeamShieldTier.none &&
                  (state == VspShieldState.locked ||
                      state == VspShieldState.next);
              expect(
                find.byIcon(Icons.lock_outline),
                locked ? findsOneWidget : findsNothing,
              );
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );
  }
}
