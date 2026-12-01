import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/ui/components/vsp_button.dart';
import 'package:vsp_application/core/ui/components/vsp_card.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/vsp_empty_state.dart';
import 'package:vsp_application/features/player/widgets/champion/champion_empty_state.dart';

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets('concise empty state keeps action and optional useful copy: $locale', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var taps = 0;
      Widget host(String subtitle) => MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: VSPEmptyState(
          icon: Icons.event,
          title: 'Empty',
          subtitle: subtitle,
          buttonText: 'Create',
          onButtonPressed: () => taps++,
        )),
      );
      await tester.pumpWidget(host(''));
      expect(find.text(''), findsNothing);
      expect(find.text('Empty'), findsOneWidget);
      await tester.tap(find.text('Create'));
      expect(taps, 1);
      await tester.pumpWidget(host('Choose a date to continue'));
      expect(find.text('Choose a date to continue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets('empty championship retains location without repeating the state: $locale', (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(body: ChampionshipsEmptyState(locationName: 'Aswan')),
      ));
      expect(find.textContaining('Aswan'), findsOneWidget);
      expect(find.textContaining('will appear'), findsNothing);
      expect(find.textContaining('ستظهر'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('canonical card and button do not add decorative shadows or gradients', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Column(children: [
      const VSPCard(child: Text('Card')),
      VSPPrimaryButton(text: 'Continue', onPressed: () {}),
    ]))));
    final card = tester.widget<Container>(find.descendant(
      of: find.byType(VSPCard), matching: find.byType(Container),
    ).first);
    final cardDecoration = card.decoration! as BoxDecoration;
    expect(cardDecoration.border, isNull);
    expect(cardDecoration.boxShadow, isNull);
    final button = tester.widget<DecoratedBox>(find.descendant(
      of: find.byType(VSPPrimaryButton), matching: find.byType(DecoratedBox),
    ).first);
    final buttonDecoration = button.decoration as BoxDecoration;
    expect(buttonDecoration.gradient, isNull);
    expect(buttonDecoration.boxShadow, isNull);
    expect(tester.takeException(), isNull);
  });
}
