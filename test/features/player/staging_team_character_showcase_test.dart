import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/my_team/staging_team_character_showcase.dart';

void main() {
  for (final count in [5, 7, 12]) {
    testWidgets('shows $count players and centers the current player at 320px',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SingleChildScrollView(
          child: StagingTeamCharacterShowcase(memberCount: count),
        )),
      ));

      final scene = find.byKey(StagingTeamCharacterShowcase.sceneKey);
      final own = find.byKey(StagingTeamCharacterShowcase.currentCharacterKey);
      expect(scene, findsOneWidget);
      expect(own, findsOneWidget);
      expect(find.descendant(of: scene, matching: find.byType(CustomPaint)),
          findsNWidgets(count));
      expect(tester.getCenter(own).dx, closeTo(tester.getCenter(scene).dx, 0.01));
      expect(find.text('Teammate characters are demo examples.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('does not invent new slots for an undersized team', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: StagingTeamCharacterShowcase(memberCount: 4)),
    ));
    expect(find.byKey(StagingTeamCharacterShowcase.sceneKey), findsNothing);
  });
}
