import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/shared/widgets/vsp_compact_section.dart';
void main() {
  for (final width in [320.0, 430.0]) {
    for (final direction in TextDirection.values) {
      testWidgets('compact section $width $direction', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: Directionality(textDirection: direction, child: const VspCompactSection(title: Text('Season shields'), children: [Text('Gold')])))));
        expect(find.text('Gold'), findsNothing);
        await tester.tap(find.text('Season shields'));
        await tester.pumpAndSettle();
        expect(find.text('Gold'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
