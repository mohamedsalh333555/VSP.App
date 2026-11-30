import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('six canonical shield assets are distinct square decodable PNGs', () async {
    const paths = [
      VSPDSGamificationAssets.shieldGold,
      VSPDSGamificationAssets.shieldPlatinum,
      VSPDSGamificationAssets.shieldDiamond,
      VSPDSGamificationAssets.shieldElite,
      VSPDSGamificationAssets.shieldLegendary,
      VSPDSGamificationAssets.shieldImmortal,
    ];
    final tiers = TeamShieldTier.values.where((tier) => tier != TeamShieldTier.none);
    expect(tiers.map((tier) => tier.assetPath), orderedEquals(paths));
    expect(paths.toSet().length, 6);
    expect(TeamShieldTier.none.assetPath, isNull);
    expect(TeamShieldTier.fromCode('silver'), TeamShieldTier.gold);
    final seen = <List<int>>[];
    for (final path in paths) {
      final data = await rootBundle.load(path);
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      expect(bytes.take(8), orderedEquals([137, 80, 78, 71, 13, 10, 26, 10]), reason: path);
      expect(seen.any((other) => other.length == bytes.length &&
          Iterable<int>.generate(bytes.length).every((i) => other[i] == bytes[i])),
          isFalse, reason: 'Duplicate shield artwork: $path');
      seen.add(bytes);
      final codec = await ui.instantiateImageCodec(bytes);
      try {
        final frame = await codec.getNextFrame();
        try {
          expect(frame.image.width, frame.image.height, reason: path);
          expect(frame.image.width, greaterThanOrEqualTo(256), reason: path);
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
    }
  });
}
