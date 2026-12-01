import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/shared/widgets/gamification/vsp_achievement_card.dart';
import 'package:vsp_application/shared/widgets/vsp_reward_reveal_overlay.dart';

void main() {
  for (final ar in [true, false]) {
    testWidgets('Compact achievement preserves detail on tap: $ar', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final title = ar ? 'مواجهة فرق مختلفة' : 'Unique opponents';
      final detail = ar ? 'واجه خمس فرق مختلفة في مباريات رسمية.' : 'Play official matches against five different teams.';
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: Directionality(
            textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
        ),
        home: Scaffold(
          body: Center(
            child: VspAchievementCard(
              width: 140,
              title: title,
              description: detail,
              icon: Icons.emoji_events_outlined,
              achievementCode: 'explorer',
              progressText: '2/5',
              isUnlocked: false,
              isArabic: ar,
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text('2/5'), findsOneWidget);
      expect(find.text(detail), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(VspAchievementCard));
      await tester.pumpAndSettle();
      expect(find.byType(VspRewardRevealOverlay), findsOneWidget);
      expect(find.text(detail), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip(ar ? 'تخطي' : 'Skip'));
      await tester.pumpAndSettle();
      expect(find.byType(VspRewardRevealOverlay), findsNothing);
    });
  }
}
