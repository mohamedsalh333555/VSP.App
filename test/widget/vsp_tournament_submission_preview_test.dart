import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/owner/widgets/tournament/wizard/tournament_submission_preview.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets(
      'owner previews at narrow width and chooses explicitly: $lang',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 520);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final answers = <bool?>[];
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    answers.add(
                      await showDialog<bool>(
                        context: context,
                        builder: (_) => const TournamentSubmissionPreview(
                          tournamentName: 'Fixture cup',
                          governorate: 'Aswan',
                          format: 'Cup',
                          teamCount: '8',
                          entryFee: '0 EGP',
                          prize: '0 EGP',
                          start: '1 January',
                          end: '3 January',
                          isEditing: false,
                        ),
                      ),
                    );
                  },
                  child: const Text('Preview'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();
        expect(find.text('Fixture cup'), findsOneWidget);
        expect(
          find.text(
            lang == 'ar' ? 'نظام البطولة: خروج المغلوب' : 'Format: Knockout',
          ),
          findsOneWidget,
        );
        expect(answers, isEmpty);
        await tester.tap(find.byKey(const ValueKey('tournament-preview-back')));
        await tester.pumpAndSettle();
        expect(answers, [false]);
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('tournament-preview-submit')),
        );
        await tester.pumpAndSettle();
        expect(answers, [false, true]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
