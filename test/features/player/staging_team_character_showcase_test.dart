import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/my_team/staging_character_preview.dart';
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
      final paints = tester.widgetList<CustomPaint>(find.descendant(
        of: scene, matching: find.byType(CustomPaint),
      ));
      expect(paints.every((widget) =>
          !(widget.painter! as PlayerCharacterPainter).allowMeshFallback), isTrue);
      expect(find.descendant(
        of: find.byType(StagingTeamCharacterShowcase),
        matching: find.byType(SquadArt),
      ), findsOneWidget);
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
  testWidgets('uses the requested slots, a team kit, and two goalkeeper outfits', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: StagingTeamCharacterShowcase(memberCount: 7, teamKit: 2),
      )),
    ));
    Offset slot(int index) => tester.getCenter(find.byKey(ValueKey('character-slot-$index')));
    final own = tester.getCenter(find.byKey(StagingTeamCharacterShowcase.currentCharacterKey));
    for (final index in [2, 4, 6]) {
      expect(slot(index).dx, greaterThan(own.dx));
      expect(slot(index + 1).dx, lessThan(own.dx));
    }
    expect(slot(6).dy, lessThan(slot(4).dy));
    expect(slot(4).dy, lessThan(slot(2).dy));
    final paints = tester.widgetList<CustomPaint>(find.descendant(
      of: find.byKey(StagingTeamCharacterShowcase.sceneKey),
      matching: find.byType(CustomPaint),
    )).map((widget) => widget.painter! as PlayerCharacterPainter);
    expect(paints.every((painter) => painter.teamKit == 2), isTrue);
    expect(paints.where((painter) => painter.goalkeeper), hasLength(2));
    expect(tester.takeException(), isNull);
  });
}
