import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/my_team/staging_match_reward.dart';

void main() {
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
