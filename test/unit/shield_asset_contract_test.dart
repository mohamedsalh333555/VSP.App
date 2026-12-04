import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vsp_application/shared/widgets/shields/vsp_shield_badge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'six canonical shield assets are distinct square decodable PNGs',
    () async {
      const paths = [
        VSPDSGamificationAssets.shieldGold,
        VSPDSGamificationAssets.shieldPlatinum,
        VSPDSGamificationAssets.shieldDiamond,
        VSPDSGamificationAssets.shieldElite,
        VSPDSGamificationAssets.shieldLegendary,
        VSPDSGamificationAssets.shieldImmortal,
      ];
      final tiers = TeamShieldTier.values.where(
        (tier) => tier != TeamShieldTier.none,
      );
      expect(tiers.map((tier) => tier.assetPath), orderedEquals(paths));
      expect(paths.toSet().length, 6);
      expect(TeamShieldTier.none.assetPath, isNull);
      final seen = <List<int>>[];
      for (final tier in TeamShieldTier.values) {
        final path = tier.assetPath ?? VSPDSGamificationAssets.badgeLocked;
        final data = await rootBundle.load(path);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        expect(
          bytes.take(8),
          orderedEquals([137, 80, 78, 71, 13, 10, 26, 10]),
          reason: path,
        );
        expect(
          seen.any(
            (other) =>
                other.length == bytes.length &&
                Iterable<int>.generate(
                  bytes.length,
                ).every((i) => other[i] == bytes[i]),
          ),
          isFalse,
          reason: 'Duplicate shield artwork: $path',
        );
        seen.add(bytes);
        final codec = await ui.instantiateImageCodec(bytes);
        try {
          final frame = await codec.getNextFrame();
          try {
            expect(frame.image.width, frame.image.height, reason: path);
            expect(frame.image.width, 512, reason: path);
            final rgba = (await frame.image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            int left = 512, top = 512, right = 0, bottom = 0;
            for (var y = 0; y < 512; y++) {
              for (var x = 0; x < 512; x++) {
                if (rgba.getUint8((y * 512 + x) * 4 + 3) == 0) continue;
                left = math.min(left, x);
                top = math.min(top, y);
                right = math.max(right, x + 1);
                bottom = math.max(bottom, y + 1);
              }
            }
            expect(
              VspShieldBadge.artworkBounds(tier),
              Rect.fromLTRB(
                left.toDouble(),
                top.toDouble(),
                right.toDouble(),
                bottom.toDouble(),
              ),
              reason: 'Visible artwork geometry changed: $path',
            );
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      }
    },
  );
}
