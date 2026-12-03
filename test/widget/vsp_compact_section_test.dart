import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/shared/widgets/vsp_compact_section.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vsp_application/features/owner/widgets/add_stadium/stadium_wizard_draft_service.dart';
import 'package:vsp_application/shared/widgets/vsp_segmented_tabs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('legacy text-only draft coordinates are not considered confirmed', () async {
    SharedPreferences.setMockInitialValues({
      'temp_stadium_location': 'Draft address',
      'temp_stadium_lat': 24.0889,
      'temp_stadium_lng': 32.8998,
    });
    final legacy = await StadiumWizardDraftService.loadDraft(null);
    expect(legacy.location, 'Draft address');
    expect(legacy.latitude, isNull);
    expect(legacy.longitude, isNull);
    await StadiumWizardDraftService.saveDouble(null, 'lat', 24.1);
    await StadiumWizardDraftService.saveDouble(null, 'lng', 32.8);
    await StadiumWizardDraftService.saveBool(null, 'map_confirmed', true);
    final confirmed = await StadiumWizardDraftService.loadDraft(null);
    expect(confirmed.latitude, 24.1);
    expect(confirmed.longitude, 32.8);
    await StadiumWizardDraftService.saveBool(null, 'map_confirmed', false);
    final cleared = await StadiumWizardDraftService.loadDraft(null);
    expect(cleared.latitude, isNull);
    expect(cleared.longitude, isNull);
  });

  for (final direction in TextDirection.values) {
    testWidgets('segmented tabs work in narrow layouts: $direction', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var active = 0;
      final labels = direction == TextDirection.rtl
          ? const ['البطولات', 'ترتيب الفرق', 'أقوى فريق']
          : const ['Tournaments', 'Rankings', 'Strongest Team'];
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Directionality(
        textDirection: direction,
        child: StatefulBuilder(builder: (context, setState) => VspSegmentedTabs(
          labels: labels,
          selectedIndex: active,
          onSelected: (index) => setState(() => active = index),
        )),
      ))));
      final first = tester.getCenter(find.text(labels.first));
      final last = tester.getCenter(find.text(labels.last));
      expect(direction == TextDirection.rtl ? first.dx > last.dx : first.dx < last.dx, isTrue);
      await tester.tap(find.text(labels.last));
      await tester.pumpAndSettle();
      expect(active, 2);
      expect(tester.takeException(), isNull);
    });
  }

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
