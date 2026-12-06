import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/tokens/vsp_tokens.dart';
import 'package:vsp_application/features/owner/widgets/dashboard/owner_pro_segmented_tabs.dart';

void main() {
  for (final arabic in [true, false]) {
    testWidgets('Owner navigation is neutral, responsive and interactive: $arabic',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var selected = 0;
      await tester.pumpWidget(MaterialApp(
        home: Directionality(
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: StatefulBuilder(builder: (context, setState) {
                return OwnerProSegmentedTabs(
                  selectedIndex: selected,
                  onTabSelected: (index) => setState(() => selected = index),
                  isArabic: arabic,
                );
              }),
            ),
          ),
        ),
      ));
      final first = find.widgetWithText(TextButton, arabic ? 'التشغيل اليومي' : 'Operations');
      final second = find.widgetWithText(TextButton, arabic ? 'التحليلات' : 'Insights');
      Color? pillColor(Finder tab) {
        final pill = find.ancestor(
          of: tab,
          matching: find.byType(AnimatedContainer),
        );
        return (tester.widget<AnimatedContainer>(pill).decoration as BoxDecoration)
            .color;
      }

      expect(pillColor(first), VSPColors.accent);
      expect(pillColor(second), Colors.transparent);
      expect(tester.getSize(first).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(second).height, greaterThanOrEqualTo(48));
      await tester.tap(second);
      await tester.pumpAndSettle();
      expect(selected, 1);
      expect(pillColor(first), Colors.transparent);
      expect(pillColor(second), VSPColors.accent);
      expect(tester.takeException(), isNull);
    });
  }
}
