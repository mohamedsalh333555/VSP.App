import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/my_team/staging_character_preview.dart';

void main() {
  testWidgets('Demo character changes kit and rotates on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: StagingCharacterPreview()),
      ),
    ));
    final preview = find.byKey(StagingCharacterPreview.canvasKey);
    CustomPainter? painter() => tester.widget<CustomPaint>(find.descendant(
          of: preview,
          matching: find.byType(CustomPaint),
        )).painter;

    expect(find.text('My character'), findsOneWidget);
    final initial = painter();
    await tester.drag(preview, const Offset(85, 0));
    await tester.pumpAndSettle();
    expect(painter(), isNot(same(initial)));
    final blue = find.widgetWithText(ChoiceChip, 'Blue');
    await tester.tap(blue);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(blue).selected, isTrue);
    expect(tester.takeException(), isNull);
  });
}
