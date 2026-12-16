import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/core/repositories/search_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/player/screens/global_search_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

class _Search implements SearchRepository {
  final calls = <String, List<Completer<Map<String, List<dynamic>>>>>{};

  @override
  Future<Map<String, List<dynamic>>> globalUnifiedSearch(String query) {
    final reply = Completer<Map<String, List<dynamic>>>();
    (calls[query] ??= []).add(reply);
    return reply.future;
  }
}

Map<String, List<dynamic>> response(String name) => {
  'stadiums': [
    Stadium(
      id: name,
      name: name,
      location: 'Aswan',
      governorate: 'Aswan',
      imageUrl: '',
      type: 'Football',
      size: '5 vs 5',
      isVerified: true,
      baths: 1,
      cafeteria: 0,
      playersPerTeam: 5,
      totalFieldCapacity: 10,
      area: 'Aswan',
      pricePerHour: 180,
    ),
  ],
};

void main() {
  for (final ar in [false, true]) {
    testWidgets(
      'only current results display, and failures can retry: ar=$ar',
      (tester) async {
        final search = _Search();
        await tester.pumpWidget(
          Provider<SearchRepository>.value(
            value: search,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              locale: Locale(ar ? 'ar' : 'en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const GlobalSearchScreen(),
            ),
          ),
        );
        final field = find.byType(TextField);
        await tester.enterText(field, 'older');
        await tester.pump(const Duration(milliseconds: 510));
        await tester.enterText(field, 'newer');
        search.calls['older']!.single.complete(response('Obsolete pitch'));
        await tester.pump(const Duration(milliseconds: 510));
        expect(find.text('Obsolete pitch'), findsNothing);
        search.calls['newer']!.single.completeError(
          StateError('fixture offline'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(ar ? 'حاول تاني' : 'Try again'));
        await tester.pump();
        expect(search.calls['newer']!.length, 2);
        search.calls['newer']!.last.complete(response('Current pitch'));
        await tester.pumpAndSettle();
        expect(find.text('Current pitch'), findsOneWidget);
        await tester.enterText(field, ' ');
        await tester.pumpAndSettle();
        expect(find.text('Current pitch'), findsNothing);
        expect(search.calls.keys, unorderedEquals(['older', 'newer']));
      },
    );
  }
}
