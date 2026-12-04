import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/widgets/team_profile/team_profile_achievements_section.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

void main() {
  for (final language in ['ar', 'en']) {
    testWidgets('public badge details at 320px and large text: $language',
        (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ar = language == 'ar';
      final team = Team(
        id: 'synthetic',
        name: 'Fixture',
        captainName: '',
        captainImageUrl: '',
        date: '',
        stadium: '',
        pricePerPerson: 0,
        currentPlayers: 5,
        maxPlayers: 12,
        wins: 20,
        matchesPlayed: 20,
        currentWinningStreak: 20,
        unlockedBadges: const ['explorer'],
      );
      await tester.pumpWidget(MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.35)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TeamProfileAchievementsSection(team: team),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final explorer = find.byKey(const ValueKey('explorer'));
      final gladiator = find.byKey(const ValueKey('gladiator'));
      expect(find.descendant(of: explorer, matching: find.text(
        ar ? 'مواجهة 5 فرق' : '5 Teams Played',
      )), findsOneWidget);
      await tester.tap(explorer);
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      expect(find.descendant(of: dialog, matching: find.text(
        ar ? 'العب ضد 5 فرق مختلفة' : 'Play against 5 different teams',
      )), findsOneWidget);
      final l10n = AppLocalizations.of(tester.element(dialog))!;
      expect(find.descendant(of: dialog, matching: find.text(l10n.completed)),
          findsOneWidget);
      await tester.tap(find.text(l10n.close));
      await tester.pumpAndSettle();

      // Match totals must not grant a badge missing from the server result.
      await tester.tap(gladiator);
      await tester.pumpAndSettle();
      expect(find.descendant(of: dialog, matching: find.text(
        ar ? 'مغلق' : 'Locked',
      )), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
