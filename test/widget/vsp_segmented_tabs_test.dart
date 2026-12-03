import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/shared/widgets/vsp_segmented_tabs.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final count in [2, 3]) {
      testWidgets('tabs select and fit on 320px: $direction $count',
          (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final labels = (direction == TextDirection.rtl
                ? ['البطولات', 'ترتيب الفرق', 'أقوى فريق']
                : ['Tournaments', 'Rankings', 'Strongest Team'])
            .take(count)
            .toList();
        var active = 0;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: StatefulBuilder(
                builder: (context, setState) => VspSegmentedTabs(
                  labels: labels,
                  selectedIndex: active,
                  onSelected: (index) => setState(() => active = index),
                ),
              ),
            ),
          ),
        ));

        final first = tester.getCenter(find.text(labels.first));
        final last = tester.getCenter(find.text(labels.last));
        expect(
          direction == TextDirection.rtl ? first.dx > last.dx : first.dx < last.dx,
          isTrue,
        );
        await tester.tap(find.text(labels.last));
        await tester.pumpAndSettle();
        expect(active, count - 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
