import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/ui/tokens/vsp_tokens.dart';
import 'staging_character_preview.dart';

/// Fictional teammates only; the center reflects the member's own options.
class StagingTeamCharacterShowcase extends StatelessWidget {
  const StagingTeamCharacterShowcase({
    required this.memberCount,
    this.currentParts = const {},
    this.teamKit = 0,
    this.goalkeeper = false,
    super.key,
  });

  static const sceneKey = ValueKey('staging-team-character-scene');
  static const currentCharacterKey = ValueKey('staging-team-character-current');
  final int memberCount;
  final int teamKit;
  final bool goalkeeper;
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
            SquadArt(builder: (art) => LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth;
              final figureWidth = math.min(114.0, width * .30);
              final centerHeight = figureWidth * 1.85;
              const slots = [
                (.82, 0.0), (.18, 0.0),
                (.69, 1.0), (.31, 1.0),
                (.61, 2.0), (.39, 2.0),
                (.89, 2.0), (.11, 2.0),
                (.88, 3.0), (.50, 3.0), (.12, 3.0),
              ];
              final depth = memberCount >= 10 ? 3 : (memberCount >= 6 ? 2 : 1);
              final step = figureWidth * .55;
              final height = centerHeight + depth * step;
              return Semantics(
                container: true,
                label: ar ? 'عرض تجريبي لعدد $memberCount لاعبين' : 'Demo lineup with $memberCount players',
                child: Column(
                  children: [
                    SizedBox(
                      key: sceneKey,
                      height: height,
                      width: width,
                      child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [VSPColors.surface, VSPColors.accent.withAlpha(22)]), borderRadius: BorderRadius.circular(VSPRadius.lg)),child: Stack(
                        children: [
                          Positioned.fill(child: IgnorePointer(child: Padding(
                            padding: const EdgeInsets.all(VSPSpacing.sm),
                            child: DecoratedBox(decoration: BoxDecoration(
                              border: Border.all(color: VSPColors.borderLight)),
                              child: Center(child: Container(width: width * .34, height: width * .34,
                                decoration: BoxDecoration(shape: BoxShape.circle,
                                  border: Border.all(color: VSPColors.borderLight)))),
                            ),
                          ))),
                          for (var index = memberCount - 2; index >= 0; index--)
                            Positioned(
                              left: width * slots[index].$1 -
                                  figureWidth * (.78 - .09 * slots[index].$2) / 2,
                              bottom: step * slots[index].$2,
                              child: _figure(
                                figureWidth * (.78 - .09 * slots[index].$2),
                                centerHeight * (.83 - .12 * slots[index].$2),
                                slots[index].$1 > .5 ? -.25 : .25,
                                _demoParts[index],
                                art: art,
                                number: index + 1,
                                keeper: index == 1 || (!goalkeeper && index == 3),
                                key: ValueKey('character-slot-${index + 2}'),
                              ),
                            ),
                          Positioned(
                            bottom: 0,
                            left: (width - figureWidth) / 2,
                            child: Semantics(
                              image: true,
                              label: ar ? 'شخصيتك في المنتصف' : 'Your character in the center',
                              child: _figure(figureWidth, centerHeight, -.12, currentParts,
                                  art: art, keeper: goalkeeper, key: currentCharacterKey),
                            ),
                          ),
                        ],
                      )),
                    ),
                    Text(ar ? 'أنت' : 'You',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: VSPColors.accent)),
                  ],
                ),
              );
            })),
          ],
        ),
      ),
    );
  }

  Widget _figure(double width, double height, double yaw, Map<String, int> parts,
      {required ui.Image? art, Key? key, bool keeper = false, int? number}) =>
      RepaintBoundary(
        key: key,
        child: SizedBox(width: width, height: height,
          child: CustomPaint(
            isComplex: true,
            painter: PlayerCharacterPainter(yaw, parts, art: art,
                allowMeshFallback: false, teamKit: teamKit,
                goalkeeper: keeper, number: number),
          ),
        ),
      );
}
