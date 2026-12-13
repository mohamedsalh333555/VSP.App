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
}
