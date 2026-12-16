import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/core/ui/components/vsp_button.dart';
import 'package:vsp_application/features/player/widgets/my_team/staging_match_reward.dart';

void main() {
  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets('reward follows the shared button at 320px in ${locale.languageCode}', (tester) async {
      tester.view.physicalSize = const Size(320, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (_, child) => MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 500),
            textScaler: TextScaler.linear(1.4),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const Scaffold(body: StagingMatchReward(round: 4, confirmedMatch: true)),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(VSPPrimaryButton), findsOneWidget);
      expect(find.byKey(const ValueKey('staging-reward-wardrobe')), findsOneWidget);
      expect(find.text(locale.languageCode == 'ar' ? 'الدولاب' : 'Wardrobe'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('confirmed demo result reveals automatically and OK returns focus signal', (tester) async {
    bool? openWardrobe;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          openWardrobe = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
            builder: (_) => const StagingDemoMatchResult(),
          ));
        },
        child: const Text('Result'),
      ),
    ))));
    await tester.tap(find.text('Result'));
    await tester.pumpAndSettle();
    expect(find.text('Demo match reward'), findsNothing);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(find.text('Red boots color'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('staging-reward-wardrobe')));
    await tester.pumpAndSettle();
    expect(openWardrobe, isTrue);
    expect(find.text('Result'), findsOneWidget);
  });
  testWidgets('an actual confirmed result is not labeled as a demo match', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: StagingMatchReward(round: 1, confirmedMatch: true),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Match reward'), findsOneWidget);
    expect(find.text('Added to your wardrobe'), findsOneWidget);
    expect(find.text('Demo match reward'), findsNothing);
  });
  testWidgets('third and fourth packs reveal different new cosmetics', (tester) async {
    for (final entry in const {3: 'Lime Sprint boots', 4: 'Match Set'}.entries) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(
        body: StagingMatchReward(round: entry.key, confirmedMatch: true),
      )));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    }
  });
  testWidgets('the second pack lists both distinct accessories', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: StagingMatchReward(round: 2),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Two new accessories'), findsOneWidget);
    expect(find.text('Headband and wrist tape'), findsOneWidget);
    expect(find.text('Red boots color'), findsNothing);
  });
}
