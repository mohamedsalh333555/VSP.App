import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/my_team/staging_match_reward.dart';

void main() {
  testWidgets('a confirmed reward is not revealed until explicitly opened', (
    tester,
  ) async {
    bool? choice;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Column(
                children: [
                  const Text('Result confirmed'),
                  TextButton(
                    onPressed: () async {
                      choice = await showStagingMatchReward(
                        context,
                        round: 1,
                        confirmedMatch: true,
                        offerBeforeReveal: true,
                      );
                    },
                    child: const Text('Show reward choice'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Show reward choice'));
    await tester.pumpAndSettle();
    expect(find.text('Red boots color'), findsNothing);
    await tester.tap(find.text('See it later'));
    await tester.pumpAndSettle();
    expect(choice, isFalse);
    expect(find.text('Result confirmed'), findsOneWidget);
    await tester.tap(find.text('Show reward choice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open reward'));
    await tester.pumpAndSettle();
    expect(find.text('Red boots color'), findsOneWidget);
    await tester.tap(find.text('Wardrobe'));
    await tester.pumpAndSettle();
    expect(choice, isTrue);
  });
}
