import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/shared/widgets/vsp_horizontal_card_rail.dart';

void main() {
  testWidgets('empty input never renders cards or a scroll rail', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: VspHorizontalCardRail(children: [])),
    ));
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(find.textContaining('Card'), findsNothing);
  });

  for (final width in [320.0, 360.0, 430.0]) {
    for (final direction in TextDirection.values) {
      testWidgets('horizontal rail $width $direction', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: Directionality(
          textDirection: direction,
          child: const SingleChildScrollView(child: Column(children: [
            VspHorizontalCardRail(children: [
              SizedBox(height: 200, child: Text('Card 1')),
              SizedBox(height: 230, child: Text('Card 2')),
              SizedBox(height: 210, child: Text('Card 3')),
            ]),
            Text('Next section'),
          ])),
        ))));
        final rail = find.byType(VspHorizontalCardRail);
        final scroll = find.descendant(of: rail, matching: find.byType(SingleChildScrollView));
        expect(tester.widget<SingleChildScrollView>(scroll).scrollDirection, Axis.horizontal);
        final first = tester.getTopLeft(find.text('Card 1'));
        final second = tester.getTopLeft(find.text('Card 2'));
        expect(first.dy, second.dy);
        expect(direction == TextDirection.ltr ? second.dx > first.dx : second.dx < first.dx, isTrue);
        await tester.drag(rail, Offset(direction == TextDirection.ltr ? -280 : 280, 0));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.text('Card 1')).dx, isNot(first.dx));
        expect(find.text('Next section'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
