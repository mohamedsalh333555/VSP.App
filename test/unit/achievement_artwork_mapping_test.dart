import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';
import 'package:vsp_application/shared/widgets/gamification/vsp_achievement_card.dart';

void main() {
  group('Arena Prestige achievement artwork', () {
    test('locked milestones always use the locked asset', () {
      expect(resolveAchievementAsset(code: 'streak_3', isUnlocked: false),
          VSPDSGamificationAssets.badgeLocked);
    });
    test('victories and unique opponents use distinct artwork', () {
      for (final code in ['streak_3', 'streak_10', 'unbeaten_5', 'first_win']) {
        expect(resolveAchievementAsset(code: code, category: 'challenge',
            isUnlocked: true), VSPDSGamificationAssets.badgeStreak);
      }
      for (final code in ['explorer', 'explorer_5', 'unique_opponents']) {
        expect(resolveAchievementAsset(code: code, category: 'challenge',
            isUnlocked: true), VSPDSGamificationAssets.badgeRival);
      }
      expect(resolveAchievementAsset(code: 'cup_hunter_3', category: 'tournament',
          isUnlocked: true), VSPDSGamificationAssets.badgeChampion);
    });
    test('each shield achievement resolves to its own tier', () {
      const assets = {
        'shield_silver': VSPDSGamificationAssets.shieldSilver,
        'shield_gold': VSPDSGamificationAssets.shieldGold,
        'shield_diamond': VSPDSGamificationAssets.shieldDiamond,
        'shield_elite': VSPDSGamificationAssets.shieldElite,
        'shield_legendary': VSPDSGamificationAssets.shieldLegendary,
        'shield_immortal': VSPDSGamificationAssets.shieldImmortal,
      };
      for (final entry in assets.entries) {
        expect(resolveAchievementAsset(code: entry.key, category: 'shield',
            isUnlocked: true), entry.value);
      }
    });
    test('legacy category fallback does not require localized title', () {
      expect(resolveAchievementAsset(category: 'streak', isUnlocked: true),
          VSPDSGamificationAssets.badgeStreak);
      expect(resolveAchievementAsset(category: 'immortal', isUnlocked: true),
          VSPDSGamificationAssets.shieldImmortal);
    });
  });
}
