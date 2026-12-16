import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/my_team/staging_character_preview.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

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
    await tester.ensureVisible(blue);
    await tester.tap(blue);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(blue).selected, isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('loads options and retries a failed save', (tester) async {
    var calls = 0;
    Map<String, int>? changed, saved;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: StagingCharacterPreview(
          initialParts: const {'hair': 1},
          onChanged: (parts) => changed = parts,
          onSave: (parts) async {
            calls++;
            if (calls == 1) throw StateError('test error');
            saved = parts;
          },
        ),
      )),
    ));
    final hair = find.byKey(const ValueKey('character-part-hair'));
    await tester.ensureVisible(hair);
    await tester.tap(hair);
    await tester.pumpAndSettle();
    final initial = find.byKey(const ValueKey('character-option-hair-1'));
    expect(tester.widget<ChoiceChip>(initial).selected, isTrue);
    final choice = find.byKey(const ValueKey('character-option-hair-2'));
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(changed, hasLength(9));
    expect(changed?['hair'], 2);
    final save = find.byKey(const ValueKey('character-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Could not save. Try again.'), findsOneWidget);
    expect(tester.widget<ChoiceChip>(choice).selected, isTrue);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved, changed);
    expect(find.text('Character saved'), findsOneWidget);
  });

  testWidgets('wardrobe previews boot swatches without saving over the current look',
      (tester) async {
    var saves = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: StagingCharacterPreview(
            teamKit: 0,
            showTitle: false,
            onSave: (_) async { saves++; },
          ),
        ),
      ),
    ));
    expect(find.text('My character'), findsNothing);
    expect(find.byKey(const ValueKey('character-part-jersey')), findsNothing);
    final white = find.byKey(const ValueKey('character-option-boots-1'));
    expect(find.byKey(const ValueKey('boot-color-1')), findsOneWidget);
    await tester.ensureVisible(white);
    await tester.tap(white);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(white).selected, isTrue);
    expect(saves, 0);
    final save = find.byKey(const ValueKey('character-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saves, 1);
  });
  for (final ar in [false, true]) {
    testWidgets('unsubmitted wardrobe edits are protected: ar=$ar', (tester) async {
      var writes = 0;
      await tester.pumpWidget(MaterialApp(
        locale: Locale(ar ? 'ar' : 'en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Wardrobe fixture')),
                  body: SingleChildScrollView(
                    child: StagingCharacterPreview(
                      teamKit: 0,
                      guardUnsavedChanges: true,
                      onSave: (_) async { writes++; },
                    ),
                  ),
                ),
              )),
              child: const Text('Open wardrobe fixture'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open wardrobe fixture'));
      await tester.pumpAndSettle();
      final white = find.byKey(const ValueKey('character-option-boots-1'));
      await tester.ensureVisible(white);
      await tester.tap(white);
      await tester.pumpAndSettle();
      expect(find.text(ar ? 'تعديلاتك لسه ما اتحفظتش' : 'Your changes are not saved'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(ar ? 'عندك تعديلات لسه ما اتحفظتش' : 'Unsaved changes'), findsOneWidget);
      await tester.tap(find.text(ar ? 'كمّل التعديل' : 'Keep editing'));
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(white).selected, isTrue);
      expect(writes, 0);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text(ar ? 'اخرج من غير حفظ' : 'Leave without saving'));
      await tester.pumpAndSettle();
      expect(find.text('Wardrobe fixture'), findsNothing);
      expect(writes, 0);
      await tester.tap(find.text('Open wardrobe fixture'));
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(white).selected, isFalse);
    });
  }

}
