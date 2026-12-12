import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/tokens/vsp_tokens.dart';
import 'staging_character_preview.dart';

/// Fictional teammates only; the center reflects the member's own options.
class StagingTeamCharacterShowcase extends StatelessWidget {
  const StagingTeamCharacterShowcase({
    required this.memberCount,
    this.currentParts = const {},
    super.key,
  });

  static const sceneKey = ValueKey('staging-team-character-scene');
  static const currentCharacterKey = ValueKey('staging-team-character-current');
  final int memberCount;
  final Map<String, int> currentParts;

  static final _demoParts = List.generate(
    11,
    (i) => Map<String, int>.unmodifiable({
      'body': i % 3,
      'face': (i ~/ 3) % 3,
      'hair': (i + i ~/ 3) % 3,
      'skin': (i + 1) % 3,
      'jersey': (i ~/ 2) % 3,
      'shorts': i % 3,
      'socks': (i + 2) % 3,
      'boots': (i ~/ 3) % 3,
      'accessory': i % 3,
    }),
    growable: false,
  );

  @override
  Widget build(BuildContext context) {
    if (memberCount < 5 || memberCount > 12) return const SizedBox.shrink();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final perSide = memberCount >= 7 ? 2 : 1;
    final backCount = memberCount - 1 - 2 * perSide;
    return Card(
      color: VSPColors.surface,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(VSPSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ar ? 'معاينة تشكيلة الفريق' : 'Team lineup preview',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: VSPSpacing.xs),
            Text(ar ? 'شخصيات الزملاء أمثلة تجريبية.' : 'Teammate characters are demo examples.',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: VSPSpacing.sm),
            LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth;
              final centerWidth = math.min(110.0, width * 0.30);
              final lane = (width - centerWidth) / 2;
              final flankWidth = math.min(74.0, lane / perSide);
              final backWidth = math.min(62.0, width / backCount);
              final centerHeight = math.min(146.0, centerWidth * 1.50);
              Widget fixture(int i, double w, double h, double yaw) =>
                  _figure(w, h, yaw, _demoParts[i], detail: 0.55);
              return Semantics(
                container: true,
                label: ar ? 'عرض تجريبي لعدد $memberCount لاعبين' : 'Demo lineup with $memberCount players',
                child: SizedBox(
                  key: sceneKey,
                  width: width,
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < backCount; i++)
                        fixture(i, backWidth, backWidth * 1.47, i.isEven ? -0.23 : 0.23),
                    ]),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      SizedBox(width: lane, child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        for (var i = 0; i < perSide; i++)
                          fixture(backCount + i, flankWidth, flankWidth * 1.50, 0.29),
                      ])),
                      Semantics(
                        image: true,
                        label: ar ? 'شخصيتك في المنتصف' : 'Your character in the center',
                        child: _figure(centerWidth, centerHeight, -0.12, currentParts,
                            detail: 0.75, key: currentCharacterKey),
                      ),
                      SizedBox(width: lane, child: Row(children: [
                        for (var i = 0; i < perSide; i++)
                          fixture(backCount + perSide + i, flankWidth, flankWidth * 1.50, -0.29),
                      ])),
                    ]),
                    Center(child: Text(ar ? 'أنت' : 'You',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: VSPColors.accent))),
                  ]),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _figure(double width, double height, double yaw, Map<String, int> parts,
      {required double detail, Key? key}) =>
      RepaintBoundary(
        key: key,
        child: SizedBox(width: width, height: height,
          child: CustomPaint(painter: PlayerCharacterPainter(yaw, parts, detail: detail))),
      );
}
